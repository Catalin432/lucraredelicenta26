import json
import os
import secrets
import sqlite3
import sys
import base64
from datetime import datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse
from urllib import request, error
import hashlib
import uuid

ROOT_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_DIR = os.path.join(ROOT_DIR, 'data')
DB_PATH = os.path.join(DATA_DIR, 'app.db')

PORT = int(os.environ.get('PORT', '4000'))
LOGMEAL_API_BASE_URL = os.environ.get('LOGMEAL_API_BASE_URL', 'https://api.logmeal.com/v2').rstrip('/')
LOGMEAL_COMPANY_TOKEN = os.environ.get('LOGMEAL_COMPANY_TOKEN', '').strip()
LOGMEAL_API_USER_TOKEN = os.environ.get('LOGMEAL_API_USER_TOKEN', '').strip()
LOGMEAL_DEFAULT_LANGUAGE = os.environ.get('LOGMEAL_DEFAULT_LANGUAGE', 'en')
LOGMEAL_DEFAULT_COUNTRY = os.environ.get('LOGMEAL_DEFAULT_COUNTRY', 'US')

os.makedirs(DATA_DIR, exist_ok=True)


def utc_now():
    return datetime.utcnow().strftime('%Y-%m-%dT%H:%M:%SZ')


def get_db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    conn = get_db()
    cur = conn.cursor()
    cur.executescript(
        """
        PRAGMA foreign_keys = ON;

        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE,
            first_name TEXT,
            last_name TEXT,
            email TEXT UNIQUE NOT NULL,
            password_hash TEXT NOT NULL,
            created_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS user_state (
            user_id INTEGER PRIMARY KEY,
            state_json TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
        );

        CREATE TABLE IF NOT EXISTS sessions (
            token TEXT PRIMARY KEY,
            user_id INTEGER NOT NULL,
            created_at TEXT NOT NULL,
            last_seen TEXT NOT NULL,
            FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
        );
        """
    )
    columns = {
        row['name']
        for row in cur.execute('PRAGMA table_info(users)').fetchall()
    }
    for column_name in ('logmeal_user_id', 'logmeal_user_token', 'logmeal_created_at'):
        if column_name not in columns:
            cur.execute(f'ALTER TABLE users ADD COLUMN {column_name} TEXT')
    conn.commit()
    conn.close()


def normalize_email(email):
    return email.strip().lower()


def hash_password(password):
    salt = secrets.token_bytes(16)
    hashed = hashlib.pbkdf2_hmac('sha256', password.encode('utf-8'), salt, 120000)
    return salt.hex() + '$' + hashed.hex()


def verify_password(password, stored):
    try:
        salt_hex, hash_hex = stored.split('$', 1)
    except ValueError:
        return False
    salt = bytes.fromhex(salt_hex)
    hashed = hashlib.pbkdf2_hmac('sha256', password.encode('utf-8'), salt, 120000)
    return hashed.hex() == hash_hex


def create_session(conn, user_id):
    token = secrets.token_hex(32)
    now = utc_now()
    conn.execute(
        'INSERT INTO sessions (token, user_id, created_at, last_seen) VALUES (?, ?, ?, ?)',
        (token, user_id, now, now),
    )
    return token


def first_non_empty_string(*values):
    for value in values:
        if isinstance(value, str) and value.strip():
            return value.strip()
    return None


def first_defined_value(*values):
    for value in values:
        if value is not None:
            return value
    return None


def first_non_empty_identifier(*values):
    for value in values:
        if isinstance(value, str) and value.strip():
            return value.strip()
        if isinstance(value, (int, float)) and not isinstance(value, bool):
            return str(int(value) if isinstance(value, float) and value.is_integer() else value)
    return None


def normalize_logmeal_label(value):
    chars = []
    for char in str(value or '').strip().lower():
        chars.append(char if char.isalnum() else '_')
    return ''.join(chars)


def walk_json(node, visitor, path=None):
    path = path or []
    visitor(node, path)
    if isinstance(node, list):
        for index, item in enumerate(node):
            walk_json(item, visitor, path + [str(index)])
        return
    if not isinstance(node, dict):
        return
    for key, value in node.items():
        walk_json(value, visitor, path + [key])


def logmeal_error_message(payload, fallback):
    if isinstance(payload, str) and payload.strip():
        return payload.strip()
    if isinstance(payload, dict):
        for key in ('message', 'error', 'msg'):
            value = payload.get(key)
            if isinstance(value, str) and value.strip():
                return value.strip()
    return fallback


def call_logmeal(endpoint, token, method='GET', json_payload=None, body=None, content_type=None):
    url = f"{LOGMEAL_API_BASE_URL}{endpoint if endpoint.startswith('/') else '/' + endpoint}"
    headers = {
        'Authorization': f'Bearer {token}',
    }
    payload = None

    if json_payload is not None:
        payload = json.dumps(json_payload).encode('utf-8')
        headers['Content-Type'] = 'application/json'
    elif body is not None:
        payload = body
        if content_type:
            headers['Content-Type'] = content_type

    req = request.Request(url, data=payload, headers=headers, method=method)
    try:
        with request.urlopen(req, timeout=60) as response:
            raw = response.read().decode('utf-8')
    except error.HTTPError as exc:
        raw = exc.read().decode('utf-8')
        try:
            payload = json.loads(raw) if raw else None
        except json.JSONDecodeError:
            payload = raw
        raise RuntimeError(logmeal_error_message(payload, f'LogMeal request failed ({exc.code}).'))

    if not raw:
        return {}
    try:
        return json.loads(raw)
    except json.JSONDecodeError:
        return {'message': raw}


def build_logmeal_multipart(image_bytes, file_name):
    boundary = f'----LogMealBoundary{uuid.uuid4().hex}'
    parts = [
        f'--{boundary}\r\n'.encode('utf-8'),
        f'Content-Disposition: form-data; name="image"; filename="{file_name}"\r\n'.encode('utf-8'),
        b'Content-Type: image/jpeg\r\n\r\n',
        image_bytes,
        b'\r\n',
        f'--{boundary}--\r\n'.encode('utf-8'),
    ]
    return b''.join(parts), f'multipart/form-data; boundary={boundary}'


def build_logmeal_username(user):
    base = first_non_empty_string(
        user['username'],
        user['email'].split('@')[0] if user['email'] else None,
        f"user_{user['id']}",
    ) or f"user_{user['id']}"
    cleaned = ''.join(char if char.isalnum() or char in '._-' else '_' for char in base)
    return f'{cleaned}_{user["id"]}'[:50]


def extract_token_from_payload(payload):
    token = first_non_empty_string(
        payload.get('token') if isinstance(payload, dict) else None,
        payload.get('userToken') if isinstance(payload, dict) else None,
        payload.get('apiUserToken') if isinstance(payload, dict) else None,
        payload.get('accessToken') if isinstance(payload, dict) else None,
    )
    if token:
        return token

    holder = {'value': None}

    def visitor(value, _path):
        if holder['value'] or not isinstance(value, dict):
            return
        holder['value'] = first_non_empty_string(
            value.get('token'),
            value.get('userToken'),
            value.get('apiUserToken'),
            value.get('accessToken'),
        )

    walk_json(payload, visitor)
    return holder['value']


def extract_user_id_from_payload(payload):
    if isinstance(payload, dict):
        direct = first_defined_value(payload.get('userId'), payload.get('id'), payload.get('user_id'))
        if direct is not None:
            return str(direct)

    holder = {'value': None}

    def visitor(value, _path):
        if holder['value'] is not None or not isinstance(value, dict):
            return
        candidate = first_defined_value(value.get('userId'), value.get('id'), value.get('user_id'))
        if candidate is not None:
            holder['value'] = str(candidate)

    walk_json(payload, visitor)
    return holder['value']


def update_logmeal_profile(token):
    try:
        call_logmeal(
            '/users/modifyUserProfileInfo',
            token,
            method='POST',
            json_payload={
                'language': LOGMEAL_DEFAULT_LANGUAGE,
                'country': LOGMEAL_DEFAULT_COUNTRY,
            },
        )
    except Exception as exc:
        print(f'LogMeal profile update skipped: {exc}', file=sys.stderr)


def create_logmeal_user_for_user(user):
    if not LOGMEAL_COMPANY_TOKEN:
        return None

    payloads = [
        {
            'username': build_logmeal_username(user),
            'email': normalize_email(user['email']),
            'password': secrets.token_urlsafe(18),
            'language': LOGMEAL_DEFAULT_LANGUAGE,
            'country': LOGMEAL_DEFAULT_COUNTRY,
        },
        {
            'username': build_logmeal_username(user),
            'email': normalize_email(user['email']),
            'password': secrets.token_urlsafe(18),
        },
    ]

    last_error = None
    for payload in payloads:
        try:
            response = call_logmeal(
                '/users/signUp',
                LOGMEAL_COMPANY_TOKEN,
                method='POST',
                json_payload=payload,
            )
            user_token = extract_token_from_payload(response)
            if not user_token:
                raise RuntimeError('LogMeal signUp response did not return an APIUser token.')

            update_logmeal_profile(user_token)
            return {
                'logmeal_user_id': extract_user_id_from_payload(response),
                'logmeal_user_token': user_token,
                'logmeal_created_at': utc_now(),
            }
        except Exception as exc:
            last_error = exc

    raise last_error or RuntimeError('Failed to create the LogMeal APIUser.')


def resolve_logmeal_token(user):
    if user['logmeal_user_token']:
        return user['logmeal_user_token']

    if LOGMEAL_COMPANY_TOKEN:
        try:
            created = create_logmeal_user_for_user(user)
            if created and created.get('logmeal_user_token'):
                conn = get_db()
                conn.execute(
                    'UPDATE users SET logmeal_user_id = ?, logmeal_user_token = ?, logmeal_created_at = ? WHERE id = ?',
                    (
                        created.get('logmeal_user_id'),
                        created['logmeal_user_token'],
                        created['logmeal_created_at'],
                        user['id'],
                    ),
                )
                conn.commit()
                conn.close()
                return created['logmeal_user_token']
        except Exception as exc:
            if not LOGMEAL_API_USER_TOKEN:
                raise
            print(f'LogMeal APIUser creation failed, falling back to shared token: {exc}', file=sys.stderr)

    if LOGMEAL_API_USER_TOKEN:
        return LOGMEAL_API_USER_TOKEN

    raise RuntimeError(
        'LogMeal is not configured. Set LOGMEAL_COMPANY_TOKEN or LOGMEAL_API_USER_TOKEN in backend/.env.'
    )


def extract_image_id(payload):
    holder = {
        'value': first_non_empty_identifier(
            payload.get('imageId') if isinstance(payload, dict) else None,
            payload.get('image_id') if isinstance(payload, dict) else None,
            payload.get('id') if isinstance(payload, dict) else None,
        )
    }
    if holder['value']:
        return holder['value']

    def visitor(value, _path):
        if holder['value'] or not isinstance(value, dict):
            return
        holder['value'] = first_non_empty_identifier(
            value.get('imageId'),
            value.get('image_id'),
            value.get('id'),
        )

    walk_json(payload, visitor)
    return holder['value']


def looks_like_nutrient_object(value):
    return (
        isinstance(value, dict)
        and first_non_empty_string(
            value.get('code'),
            value.get('name'),
            value.get('label'),
            value.get('nutritional_indicator'),
            value.get('nutritionalIndicator'),
            value.get('nutrient'),
        ) is not None
        and isinstance(
            first_defined_value(
                value.get('value'),
                value.get('amount'),
                value.get('quantity'),
                value.get('qty'),
                value.get('total'),
            ),
            (int, float),
        )
    )


def is_better_path_for_totals(path_tokens):
    path = [normalize_logmeal_label(token) for token in path_tokens]
    if any('per_item' in token for token in path):
        return False
    return any(token in ('nutritional_info', 'nutritionalinfo', 'nutrition', 'summary', 'total') for token in path)


def extract_nutrition_collection(payload):
    if isinstance(payload, dict) and isinstance(payload.get('nutritional_info'), list):
        return payload['nutritional_info']

    holder = {'value': None}

    def visitor(value, path_tokens):
        if holder['value'] is not None or not isinstance(value, list) or not value:
            return
        if all(looks_like_nutrient_object(item) for item in value) and is_better_path_for_totals(path_tokens):
            holder['value'] = value

    walk_json(payload, visitor)
    return holder['value']


def nutrient_value_from_collection(collection, matchers):
    if not isinstance(collection, list):
        return None
    for item in collection:
        label = normalize_logmeal_label(
            ' '.join(
                str(part)
                for part in (
                    item.get('code'),
                    item.get('name'),
                    item.get('label'),
                    item.get('nutritional_indicator'),
                    item.get('nutritionalIndicator'),
                    item.get('nutrient'),
                )
                if part
            )
        )
        if not any(matcher in label for matcher in matchers):
            continue
        value = first_defined_value(
            item.get('value'),
            item.get('amount'),
            item.get('quantity'),
            item.get('qty'),
            item.get('total'),
        )
        if isinstance(value, (int, float)):
            return round(value)
    return None


def find_direct_numeric_value(payload, matchers):
    holder = {'value': None}

    def visitor(value, path_tokens):
        if holder['value'] is not None or not isinstance(value, (int, float)):
            return
        current = normalize_logmeal_label(path_tokens[-1] if path_tokens else '')
        if any(matcher in current for matcher in matchers):
            holder['value'] = round(value)

    walk_json(payload, visitor)
    return holder['value']


def extract_macros(payload):
    collection = extract_nutrition_collection(payload)
    return {
        'calories': nutrient_value_from_collection(collection, ('calor', 'kcal', 'enerc'))
        or find_direct_numeric_value(payload, ('calor', 'kcal', 'energy', 'enerc'))
        or 0,
        'protein': nutrient_value_from_collection(collection, ('protein', 'procnt'))
        or find_direct_numeric_value(payload, ('protein', 'procnt'))
        or 0,
        'carbs': nutrient_value_from_collection(collection, ('carb', 'carbo', 'chocdf'))
        or find_direct_numeric_value(payload, ('carb', 'carbo', 'chocdf'))
        or 0,
        'fats': nutrient_value_from_collection(collection, ('fat', 'lipid'))
        or find_direct_numeric_value(payload, ('fat', 'lipid'))
        or 0,
    }


def extract_food_names(payload):
    names = []

    def push_name(value):
        if not isinstance(value, str):
            return
        normalized = value.strip()
        if not normalized or len(normalized) < 2 or len(normalized) > 80:
            return
        if normalized not in names:
            names.append(normalized)

    if isinstance(payload, dict) and isinstance(payload.get('foodNames'), list):
        for item in payload['foodNames']:
            push_name(item)

    def visitor(value, _path):
        if not isinstance(value, dict):
            return
        push_name(value.get('foodName'))
        push_name(value.get('food_name'))
        push_name(value.get('dishName'))
        push_name(value.get('name'))
        push_name(value.get('label'))

    walk_json(payload, visitor)
    return names


def build_meal_title(*payloads):
    names = []
    for payload in payloads:
        for name in extract_food_names(payload):
            if name not in names:
                names.append(name)
    if not names:
        return 'Detected meal'
    return ', '.join(names[:3])


class Handler(BaseHTTPRequestHandler):
    def _set_headers(self, status=200):
        self.send_response(status)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, PUT, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type, Authorization')
        self.end_headers()

    def _json_response(self, status, payload):
        self._set_headers(status)
        self.wfile.write(json.dumps(payload).encode('utf-8'))

    def _read_json(self):
        length = int(self.headers.get('Content-Length', '0'))
        if length == 0:
            return None
        raw = self.rfile.read(length).decode('utf-8')
        try:
            return json.loads(raw)
        except json.JSONDecodeError:
            return None

    def _auth_user_id(self):
        header = self.headers.get('Authorization', '')
        if not header.startswith('Bearer '):
            return None
        token = header[7:]
        conn = get_db()
        row = conn.execute('SELECT user_id FROM sessions WHERE token = ?', (token,)).fetchone()
        if row:
            conn.execute('UPDATE sessions SET last_seen = ? WHERE token = ?', (utc_now(), token))
            conn.commit()
            user_id = row['user_id']
        else:
            user_id = None
        conn.close()
        return user_id

    def do_OPTIONS(self):
        self._set_headers(204)

    def do_GET(self):
        path = urlparse(self.path).path
        if path == '/health':
            return self._json_response(200, {'ok': True})

        if path == '/me':
            user_id = self._auth_user_id()
            if not user_id:
                return self._json_response(401, {'error': 'Missing or invalid token.'})
            conn = get_db()
            row = conn.execute(
                'SELECT id, username, first_name, last_name, email, created_at FROM users WHERE id = ?',
                (user_id,),
            ).fetchone()
            conn.close()
            if not row:
                return self._json_response(404, {'error': 'User not found.'})
            return self._json_response(200, {'user': dict(row)})

        if path == '/state':
            user_id = self._auth_user_id()
            if not user_id:
                return self._json_response(401, {'error': 'Missing or invalid token.'})
            conn = get_db()
            row = conn.execute(
                'SELECT state_json, updated_at FROM user_state WHERE user_id = ?',
                (user_id,),
            ).fetchone()
            conn.close()
            if not row:
                return self._json_response(200, {'state': None})
            return self._json_response(
                200,
                {
                    'state': json.loads(row['state_json']),
                    'updatedAt': row['updated_at'],
                },
            )

        return self._json_response(404, {'error': 'Not found.'})

    def do_DELETE(self):
        path = urlparse(self.path).path
        if path != '/me':
            return self._json_response(404, {'error': 'Not found.'})

        user_id = self._auth_user_id()
        if not user_id:
            return self._json_response(401, {'error': 'Missing or invalid token.'})

        conn = get_db()
        cur = conn.execute('DELETE FROM users WHERE id = ?', (user_id,))
        conn.commit()
        conn.close()

        if cur.rowcount == 0:
            return self._json_response(404, {'error': 'User not found.'})

        return self._json_response(200, {'ok': True})

    def do_POST(self):
        path = urlparse(self.path).path
        if path not in ('/auth/register', '/auth/login', '/logmeal/analyze-meal'):
            return self._json_response(404, {'error': 'Not found.'})

        payload = self._read_json() or {}

        if path == '/auth/register':
            email = payload.get('email')
            password = payload.get('password')
            if not email or not password:
                return self._json_response(400, {'error': 'Email and password are required.'})

            username = payload.get('username')
            first_name = payload.get('firstName')
            last_name = payload.get('lastName')

            normalized_email = normalize_email(email)
            conn = get_db()
            existing = conn.execute(
                'SELECT id FROM users WHERE email = ? OR username = ?',
                (normalized_email, username),
            ).fetchone()
            if existing:
                conn.close()
                return self._json_response(409, {'error': 'User already exists.'})

            password_hash = hash_password(password)
            created_at = utc_now()

            cur = conn.execute(
                'INSERT INTO users (username, first_name, last_name, email, password_hash, created_at) '
                'VALUES (?, ?, ?, ?, ?, ?)',
                (username, first_name, last_name, normalized_email, password_hash, created_at),
            )
            user_id = cur.lastrowid
            token = create_session(conn, user_id)
            conn.commit()
            conn.close()
            return self._json_response(201, {'token': token})

        if path == '/auth/login':
            email = payload.get('email')
            password = payload.get('password')
            if not email or not password:
                return self._json_response(400, {'error': 'Email and password are required.'})

            normalized_email = normalize_email(email)
            conn = get_db()
            user = conn.execute('SELECT * FROM users WHERE email = ?', (normalized_email,)).fetchone()
            if not user:
                conn.close()
                return self._json_response(401, {'error': 'Invalid credentials.'})

            if not verify_password(password, user['password_hash']):
                conn.close()
                return self._json_response(401, {'error': 'Invalid credentials.'})

            token = create_session(conn, user['id'])
            conn.commit()
            conn.close()
            return self._json_response(200, {'token': token})

        if path == '/logmeal/analyze-meal':
            user_id = self._auth_user_id()
            if not user_id:
                return self._json_response(401, {'error': 'Missing or invalid token.'})

            image_base64 = payload.get('imageBase64')
            file_name = first_non_empty_string(payload.get('fileName'), 'meal.jpg')
            if not isinstance(image_base64, str) or not image_base64:
                return self._json_response(400, {'error': 'Image payload missing.'})

            conn = get_db()
            user = conn.execute('SELECT * FROM users WHERE id = ?', (user_id,)).fetchone()
            conn.close()
            if not user:
                return self._json_response(404, {'error': 'User not found.'})

            try:
                logmeal_token = resolve_logmeal_token(user)
                image_bytes = base64.b64decode(image_base64)
                if not image_bytes:
                    return self._json_response(400, {'error': 'Invalid image payload.'})

                multipart_body, content_type = build_logmeal_multipart(image_bytes, file_name)
                segmentation_payload = call_logmeal(
                    '/image/segmentation/complete',
                    logmeal_token,
                    method='POST',
                    body=multipart_body,
                    content_type=content_type,
                )

                image_id = extract_image_id(segmentation_payload)
                if not image_id:
                    raise RuntimeError('LogMeal did not return an imageId.')

                try:
                    nutrition_payload = call_logmeal(
                        '/nutrition/recipe/nutritionalInfo',
                        logmeal_token,
                        method='POST',
                        json_payload={'imageId': image_id},
                    )
                except Exception:
                    nutrition_payload = call_logmeal(
                        '/nutrition/recipe/nutritionalInfo',
                        logmeal_token,
                        method='POST',
                        json_payload={'image_id': image_id},
                    )

                try:
                    intake_payload = call_logmeal(
                        f'/intake/{image_id}',
                        logmeal_token,
                    )
                except Exception:
                    intake_payload = None

                macros = extract_macros(nutrition_payload)
                return self._json_response(
                    200,
                    {
                        'meal': {
                            'imageId': image_id,
                            'title': build_meal_title(intake_payload, nutrition_payload, segmentation_payload),
                            'calories': macros['calories'],
                            'protein': macros['protein'],
                            'carbs': macros['carbs'],
                            'fats': macros['fats'],
                        }
                    },
                )
            except Exception as exc:
                return self._json_response(502, {'error': str(exc)})

        return self._json_response(404, {'error': 'Not found.'})

    def do_PUT(self):
        path = urlparse(self.path).path
        if path != '/state':
            return self._json_response(404, {'error': 'Not found.'})

        user_id = self._auth_user_id()
        if not user_id:
            return self._json_response(401, {'error': 'Missing or invalid token.'})

        payload = self._read_json()
        if payload is None:
            return self._json_response(400, {'error': 'Invalid JSON.'})

        state = payload.get('state') if isinstance(payload, dict) else payload
        if state is None:
            return self._json_response(400, {'error': 'State payload missing.'})

        state_json = json.dumps(state)
        updated_at = utc_now()

        conn = get_db()
        conn.execute(
            'INSERT INTO user_state (user_id, state_json, updated_at) VALUES (?, ?, ?) '
            'ON CONFLICT(user_id) DO UPDATE SET state_json = excluded.state_json, updated_at = excluded.updated_at',
            (user_id, state_json, updated_at),
        )
        conn.commit()
        conn.close()
        return self._json_response(200, {'ok': True, 'updatedAt': updated_at})


def main():
    init_db()
    server = ThreadingHTTPServer(('0.0.0.0', PORT), Handler)
    print(f'Python backend running on http://localhost:{PORT}')
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == '__main__':
    main()
