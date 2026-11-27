import os
import tempfile

_tmp = tempfile.mkdtemp()
os.environ["DATABASE_URL"] = f"sqlite:///{_tmp}/test.db"
os.environ["UPLOAD_DIR"] = f"{_tmp}/uploads"
os.environ["ANTHROPIC_API_KEY"] = ""

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402

from app.main import app  # noqa: E402


@pytest.fixture(scope="session")
def client():
    with TestClient(app) as c:
        yield c


@pytest.fixture()
def auth(client):
    import uuid
    email = f"{uuid.uuid4().hex[:8]}@test.io"
    r = client.post("/auth/register", json={"email": email, "password": "supersecret1", "name": "Sana"})
    assert r.status_code == 201
    return {"Authorization": f"Bearer {r.json()['access_token']}"}
