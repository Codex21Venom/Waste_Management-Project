# app.py
import os
from flask import Flask
from flask_jwt_extended import JWTManager
from models import db
from routes import register, login, upload_image, dashboard

app = Flask(__name__)

# App configuration – adjust SECRET_KEY and database URI for production use.
app.config['SECRET_KEY'] = 'super-secret-key'
app.config['JWT_SECRET_KEY'] = 'jwt-secret-string'
app.config['SQLALCHEMY_DATABASE_URI'] = 'sqlite:///waste_management.db'
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False
app.config['UPLOAD_FOLDER'] = os.path.join(os.getcwd(), 'uploads')

# Create upload directory if it does not exist.
if not os.path.exists(app.config['UPLOAD_FOLDER']):
    os.makedirs(app.config['UPLOAD_FOLDER'])

# Initialize extensions.
db.init_app(app)
jwt = JWTManager(app)

with app.app_context():
    db.create_all()  # Create all tables

# Register API endpoints.
app.add_url_rule('/api/register', view_func=register, methods=['POST'])
app.add_url_rule('/api/login', view_func=login, methods=['POST'])
app.add_url_rule('/api/upload', view_func=upload_image, methods=['POST'])
app.add_url_rule('/api/dashboard', view_func=dashboard, methods=['GET'])

if __name__ == '__main__':
    app.run(debug=True)
