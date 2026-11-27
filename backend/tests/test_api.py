import io


def test_auth_required(client):
    assert client.get("/profile").status_code == 401


def test_profile_targets(client, auth):
    r = client.put("/profile", headers=auth, json={"sex": "male", "age": 28, "height_cm": 180,
                                                   "weight_kg": 80, "activity": "active",
                                                   "goal": "gain", "allergies": ["gluten"]})
    assert r.status_code == 200
    assert r.json()["targets"]["kcal"] > 2800


def test_full_scan_flow(client, auth):
    client.put("/profile", headers=auth, json={"allergies": ["poisson"]})
    r = client.post("/scans", headers=auth, files={"image": ("meal.jpg", io.BytesIO(b"\xff\xd8fake"), "image/jpeg")})
    assert r.status_code == 202
    sid = r.json()["id"]
    scan = client.get(f"/scans/{sid}", headers=auth).json()  # le background task s'exécute avant le retour du TestClient
    assert scan["status"] == "done", scan
    assert scan["provider"] == "mock"
    assert scan["totals"]["kcal"] > 300
    assert any(i["needs_confirmation"] for i in scan["items"])  # "sauce inconnue"

    # correction : portion de riz
    rice = next(i for i in scan["items"] if i["food_name"] == "riz basmati cuit")
    patched = client.patch(f"/scans/{sid}/items/{rice['id']}", headers=auth, json={"grams": 100}).json()
    new_rice = next(i for i in patched["items"] if i["id"] == rice["id"])
    assert new_rice["kcal"] == 130 and new_rice["user_corrected"]

    # validation du repas, puis résumé du jour
    m = client.post("/meals", headers=auth, json={"scan_id": sid, "meal_type": "lunch"})
    assert m.status_code == 201
    assert client.post("/meals", headers=auth, json={"scan_id": sid}).status_code == 409
    s = client.get("/meals/summary", headers=auth).json()
    assert len(s["meals"]) == 1 and s["totals"]["kcal"] > 0
    assert client.get("/insights/weekly", headers=auth).status_code == 200


def test_scan_isolation_between_users(client, auth):
    import uuid
    r = client.post("/scans", headers=auth, files={"image": ("m.png", io.BytesIO(b"x"), "image/png")})
    sid = r.json()["id"]
    other = client.post("/auth/register", json={"email": f"{uuid.uuid4().hex[:6]}@o.io", "password": "supersecret1"}).json()
    h2 = {"Authorization": f"Bearer {other['access_token']}"}
    assert client.get(f"/scans/{sid}", headers=h2).status_code == 404


def test_rejects_bad_upload(client, auth):
    r = client.post("/scans", headers=auth, files={"image": ("a.txt", io.BytesIO(b"hi"), "text/plain")})
    assert r.status_code == 415
