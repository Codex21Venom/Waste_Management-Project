# utils.py
import numpy as np
from PIL import Image
import tensorflow as tf
import imagehash

# *****************************************************************
# Load the pre-trained waste classification model (TensorFlow)
# (Make sure to export your model as "waste_classifier.h5" in your deployment)
# *****************************************************************
classifier_model = tf.keras.models.load_model('waste_classifier.h5')
# The index-to-category mapping. Adjust according to your model.
CATEGORIES = ['plastic', 'organic', 'radioactive', 'metal', 'glass']


def classify_waste(image_path):
    """
    Preprocess the image and classify into a waste category.
    """
    image = Image.open(image_path).convert("RGB")
    image = image.resize((224, 224))
    image_array = np.array(image) / 255.0
    image_array = np.expand_dims(image_array, axis=0)  # batch dimension
    preds = classifier_model.predict(image_array)
    idx = np.argmax(preds, axis=1)[0]
    return CATEGORIES[idx]


def compute_image_hash(image_path):
    """
    Compute a perceptual hash of the image.
    """
    img = Image.open(image_path)
    return str(imagehash.average_hash(img))


def is_duplicate(image_hash, session, threshold=5):
    """
    Check the database for a similar image.
    A lower hamming-distance (<= threshold) indicates duplicate/redundant images.
    """
    from models import ImageUpload  # avoid circular import
    uploads = ImageUpload.query.all()
    current_hash = imagehash.hex_to_hash(image_hash)
    for upload in uploads:
        stored_hash = imagehash.hex_to_hash(upload.image_hash)
        if current_hash - stored_hash <= threshold:
            return True
    return False


def get_waste_advice(category):
    """
    Return advice based on the waste category.
    """
    advice_dict = {
        "plastic": "Recycle thoroughly and search for plastic waste management facilities.",
        "organic": "Consider composting or local organic recycling programs.",
        "radioactive": "Alert local authorities or specialized hazardous waste services immediately!",
        "metal": "Recycle metals according to local guidelines.",
        "glass": "Glass can typically be recycled; check your municipality's recycling program.",
    }
    return advice_dict.get(category, "Consult local waste management guidelines.")
