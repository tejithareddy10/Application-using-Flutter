from flask import Flask, request, jsonify
from flask_cors import CORS
from PIL import Image
import numpy as np
import os

app = Flask(__name__)
CORS(app)   # ✅ allows Flutter to connect

UPLOAD_FOLDER = "uploads"
os.makedirs(UPLOAD_FOLDER, exist_ok=True)


# 🧠 Room analysis logic
def analyze_room(image_path, budget):
    img = Image.open(image_path)
    img = img.resize((300, 300))

    img_array = np.array(img)
    brightness = np.mean(img_array)

    width, height = img.size
    room_size = "Large Room" if width * height > 200000 else "Small Room"

    # Detect room type
    if brightness < 80:
        room_type = "Bedroom"
    elif brightness < 150:
        room_type = "Living Room"
    else:
        room_type = "Modern Room"

    suggestions = []

    # Lighting suggestion
    if brightness < 100:
        suggestions.append("Increase lighting and use light wall colors")
    else:
        suggestions.append("Use warm lighting and decor lamps")

    # Room-based suggestions
    if room_type == "Bedroom":
        suggestions.append("Add bed, wardrobe, and side tables")
    elif room_type == "Living Room":
        suggestions.append("Add sofa, center table, and TV unit")
    else:
        suggestions.append("Use minimal modern furniture")

    # Budget-based furniture
    if budget < 30000:
        furniture = [
            {"name": "Budget Sofa", "link": "https://www.amazon.in/s?k=budget+sofa"},
            {"name": "Plastic Table", "link": "https://www.amazon.in/s?k=plastic+table"}
        ]
        cost = "Under ₹30,000"

    elif budget < 80000:
        furniture = [
            {"name": "Wooden Sofa", "link": "https://www.amazon.in/s?k=wooden+sofa"},
            {"name": "Coffee Table", "link": "https://www.amazon.in/s?k=coffee+table"}
        ]
        cost = "₹30,000 - ₹80,000"

    else:
        furniture = [
            {"name": "Luxury Sofa", "link": "https://www.amazon.in/s?k=luxury+sofa"},
            {"name": "Designer Lighting", "link": "https://www.amazon.in/s?k=designer+lamp"}
        ]
        cost = "Above ₹80,000"

    return {
        "room_type": room_type,
        "room_size": room_size,
        "suggestions": suggestions,
        "estimated_cost": cost,
        "furniture": furniture
    }


# 📸 Upload API (FIXED VERSION)
@app.route("/upload", methods=["POST"])
def upload_image():
    try:
        # Check image
        if "image" not in request.files:
            return jsonify({"error": "No image received"}), 400

        file = request.files["image"]

        if file.filename == "":
            return jsonify({"error": "Empty file"}), 400

        # Get budget
        budget = int(request.form.get("budget", 0))

        # Save image
        filepath = os.path.join(UPLOAD_FOLDER, file.filename)
        file.save(filepath)

        # Analyze
        result = analyze_room(filepath, budget)

        return jsonify(result), 200

    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/")
def home():
    return "Backend Running Successfully"


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000, debug=True)