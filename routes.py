# routes.py
import os
from flask import request, jsonify, current_app
from werkzeug.security import generate_password_hash, check_password_hash
from werkzeug.utils import secure_filename
from flask_jwt_extended import (
    jwt_required,
    create_access_token,
    get_jwt_identity
)
from models import db, User, ImageUpload
from utils import classify_waste, compute_image_hash, is_duplicate, get_waste_advice


def register():
    data = request.get_json()
    if not data:
        return jsonify({"msg": "Missing JSON in body"}), 400

    username = data.get('username')
    email = data.get('email')
    password = data.get('password')
    name = data.get('name', '')
    address = data.get('address', '')

    if not username or not email or not password:
        return jsonify({"msg": "Username, email and password required"}), 400

    # Check if user exists
    if User.query.filter((User.username == username) | (User.email == email)).first():
        return jsonify({"msg": "User with that username or email already exists"}), 400

    hashed = generate_password_hash(password)
    new_user = User(username=username, email=email, password=hashed, name=name, address=address)
    db.session.add(new_user)
    db.session.commit()
    return jsonify({"msg": "User registered successfully"}), 201


def login():
    data = request.get_json()
    if not data:
        return jsonify({"msg": "Missing JSON in body"}), 400

    username = data.get('username')
    password = data.get('password')
    if not username or not password:
        return jsonify({"msg": "Username and password required"}), 400

    user = User.query.filter_by(username=username).first()
    if user and check_password_hash(user.password, password):
        token = create_access_token(identity=user.id)
        return jsonify({"access_token": token, "msg": "Login successful"}), 200
    else:
        return jsonify({"msg": "Invalid credentials"}), 400


@jwt_required()
def upload_image():
    user_id = get_jwt_identity()

    if 'image' not in request.files:
        return jsonify({"msg": "No image file part in the request"}), 400

    image_file = request.files['image']
    if image_file.filename == '':
        return jsonify({"msg": "No file selected for uploading"}), 400

    # Retrieve GPS coordinates (as strings via form-data)
    gps_lat = request.form.get('gps_lat')
    gps_long = request.form.get('gps_long')

    filename = secure_filename(image_file.filename)
    upload_folder = current_app.config["UPLOAD_FOLDER"]
    file_path = os.path.join(upload_folder, filename)
    image_file.save(file_path)

    # Compute a perceptual hash and check for duplicates
    img_hash = compute_image_hash(file_path)
    if is_duplicate(img_hash, db.session):
        os.remove(file_path)  # remove duplicate from storage
        return jsonify({"msg": "Duplicate image detected. Upload aborted."}), 400

    # Run the waste classifier ML model
    category = classify_waste(file_path)
    advice = get_waste_advice(category)

    # Create a new upload record in the database
    new_upload = ImageUpload(
        filename=filename,
        category=category,
        gps_lat=float(gps_lat) if gps_lat else None,
        gps_long=float(gps_long) if gps_long else None,
        image_hash=img_hash,
        advice=advice,
        user_id=user_id
    )
    db.session.add(new_upload)

    # Award 2 credit points per unique upload.
    user = User.query.get(user_id)
    user.credit_points += 2

    # Check reward system: award a gift card every time 100 points is reached.
    gift_card_awarded = False
    if user.credit_points >= 100:
        # For demo purposes we simply flag that a gift card is awarded and deduct 100 points.
        gift_card_awarded = True
        user.credit_points -= 100  # reset or deduct points accordingly

    db.session.commit()

    response_data = {
        "msg": "Image upload successful",
        "category": category,
        "advice": advice,
        "gift_card_awarded": gift_card_awarded,
        "current_credit": user.credit_points
    }
    return jsonify(response_data), 200


@jwt_required()
def dashboard():
    user_id = get_jwt_identity()
    user = User.query.get(user_id)
    if not user:
        return jsonify({"msg": "User not found"}), 400

    uploads = ImageUpload.query.filter_by(user_id=user_id).all()
    uploads_data = [{
        "filename": upload.filename,
        "category": upload.category,
        "timestamp": upload.timestamp.isoformat()
    } for upload in uploads]

    data = {
        "name": user.name,
        "address": user.address,
        "credit_points": user.credit_points,
        "uploads": uploads_data
    }
    return jsonify(data), 200
