# models.py
from flask_sqlalchemy import SQLAlchemy

db = SQLAlchemy()

class User(db.Model):
    __tablename__ = "users"
    
    id = db.Column(db.Integer, primary_key=True)
    username = db.Column(db.String(80), unique=True, nullable=False)
    email = db.Column(db.String(120), unique=True, nullable=False)
    password = db.Column(db.String(120), nullable=False)
    name = db.Column(db.String(120))
    address = db.Column(db.String(200))
    credit_points = db.Column(db.Integer, default=0)
    
    uploads = db.relationship('ImageUpload', backref='user', lazy=True)


class ImageUpload(db.Model):
    __tablename__ = "image_uploads"

    id = db.Column(db.Integer, primary_key=True)
    filename = db.Column(db.String(200), nullable=False)
    category = db.Column(db.String(50), nullable=False)
    gps_lat = db.Column(db.Float, nullable=True)
    gps_long = db.Column(db.Float, nullable=True)
    image_hash = db.Column(db.String(64), nullable=False)
    advice = db.Column(db.Text, nullable=True)
    user_id = db.Column(db.Integer, db.ForeignKey('users.id'), nullable=False)
    timestamp = db.Column(db.DateTime, server_default=db.func.now())
