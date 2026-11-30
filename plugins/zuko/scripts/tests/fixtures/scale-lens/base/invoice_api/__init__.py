"""The invoice-api Flask app."""
from flask import Flask


def create_app():
    from routes import export

    app = Flask(__name__)
    app.register_blueprint(export.bp)
    return app
