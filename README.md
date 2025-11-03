# EcoDispose — Waste Management & Reporting

A combined backend and mobile client to help users report waste dumps by uploading images, get automatic waste classification, receive disposal advice, and earn reward points.

This repository contains:
- A Flask backend API that handles user registration/login, image uploads, simple duplicate detection (image hashing), waste classification (TensorFlow model), and a user dashboard.
- A Flutter mobile app (in `mobile_app/`) named "EcoDispose" to capture images, attach location, and submit them to the backend.

Table of Contents
-----------------
- Features
- Architecture
- Quickstart (Windows PowerShell)
- API Endpoints
- Mobile App (Flutter)
- Model and data notes
- Security & Deployment
- Contributing
- License

Features
--------
- User registration & JWT authentication
- Image upload with GPS coordinates
- Perceptual image hashing to avoid duplicate uploads
- Waste classification using a TensorFlow model (categories: plastic, organic, radioactive, metal, glass)
- Per-upload advice + credit points and a simple reward threshold (gift card after 100 points)

Project architecture
--------------------
- app.py — Flask application entrypoint, config, route registration
- models.py — SQLAlchemy models: User and ImageUpload
- routes.py — API views for register, login, upload, dashboard
- utils.py — ML classifier wrapper, image hashing, duplicate check, advice
- requirements.txt — Python dependencies
- mobile_app/main.dart — Flutter client (UI, camera, location, network calls)

Quickstart (Windows PowerShell)
------------------------------
1. Create a Python virtual environment (recommended folder name: `venv` — already in `.gitignore`):

	```powershell
	python -m venv venv
	.\venv\Scripts\Activate.ps1
	```

2. Install dependencies:

	```powershell
	pip install -r requirements.txt
	```

3. Place your trained TensorFlow Keras model file `waste_classifier.h5` in the project root (required by `utils.py`).

4. (Optional) Set secure secrets instead of the defaults in `app.py` or via environment variables. For local testing you can edit `app.config` directly but DO NOT commit secrets.

5. Start the Flask server (development):

	```powershell
	python app.py
	```

	The backend listens on http://127.0.0.1:5000 by default.

6. Run the mobile app (from `mobile_app/`):

	```powershell
	cd mobile_app
	flutter pub get
	flutter run
	```

API Endpoints (backend)
-----------------------
Base URL: http://YOUR_SERVER_IP:5000 (change for production)

1) POST /api/register
- Body (JSON): {"username": "user1", "email": "a@b.com", "password": "pass123", "name": "Name", "address": "Addr"}
- Response: 201 Created with success message

2) POST /api/login
- Body (JSON): {"username": "user1", "password": "pass123"}
- Response: 200 OK with {"access_token": "<JWT>"}

3) POST /api/upload
- Authentication: Bearer <JWT>
- multipart/form-data fields:
  - image: file
  - gps_lat: optional latitude
  - gps_long: optional longitude
- Success: {"msg": "Image upload successful","category": "plastic","advice": "...","gift_card_awarded": false,"current_credit": 12}
- Example (curl):

  ```bash
  curl -X POST "http://127.0.0.1:5000/api/upload" \
	 -H "Authorization: Bearer $TOKEN" \
	 -F "image=@path/to/photo.jpg" \
	 -F "gps_lat=12.34" -F "gps_long=56.78"
  ```

4) GET /api/dashboard
- Authentication: Bearer <JWT>
- Response: user profile, credit points, and list of uploads

Model and data notes
--------------------
- `utils.classifier_model` loads `waste_classifier.h5`. Provide a model that accepts 224x224 RGB images and outputs predictions matching CATEGORIES in `utils.py`.
- `utils.is_duplicate` uses perceptual hashing (imagehash.average_hash) and compares against stored upload hashes. A threshold of 5 Hamming distance is used by default.

Security & deployment notes
---------------------------
- Replace `SECRET_KEY` and `JWT_SECRET_KEY` with strong secrets and do not commit them. Use environment variables or a secrets manager for production.
- The repo currently uses SQLite for simplicity (`waste_management.db`). For production, switch to PostgreSQL/MySQL and update `SQLALCHEMY_DATABASE_URI`.
- Use Gunicorn + a reverse proxy (NGINX) for production; `requirements.txt` already includes `gunicorn`.
- Large model files and the `venv/` folder should not be committed — `.gitignore` includes `venv/`.

Mobile app notes
----------------
- The Flutter app uses packages such as `image_picker`, `geolocator`, `http`, and `shared_preferences`.
- Update the server URL references in `mobile_app/main.dart` to point to your running backend (replace `http://YOUR_SERVER_IP:5000`).
- The mobile client handles onboarding, login/register, capturing image, preview with location, and uploading.

Tests & verification
--------------------
- You can test the API using `curl`, Postman, or a quick Python script that fetches a JWT and uploads an image.
- Confirm the `uploads/` directory is created and the trained model `waste_classifier.h5` loads successfully before heavy testing.

Contributing
------------
1. Fork the repo
2. Create a feature branch: `git checkout -b feature/my-change`
3. Commit your changes
4. Open a Pull Request describing the change

License
-------
This project does not currently specify a license in the repo. If you want to use an open-source license, MIT is a good default — add a `LICENSE` file if you accept that.

Contact
-------
If you need help integrating or securing the model, or want suggestions for productionizing the app, open an issue or reach out via your GitHub profile.

----
Generated README (based on project files). If you'd like a shorter or more visual README (with badges, screenshots, or architecture diagrams), tell me which sections to expand and I will update it.
