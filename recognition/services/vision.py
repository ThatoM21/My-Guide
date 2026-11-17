from pathlib import Path

from google.cloud import vision
from google.oauth2 import service_account

from recognition.services.qwen import (
    recognize_landmark_qwen,
)

KEY_FILE = (
    Path(__file__).resolve().parent
    / "myguide-image-recognition-97.json"
)

credentials = (
    service_account.Credentials
    .from_service_account_file(
        str(KEY_FILE)
    )
)

client = vision.ImageAnnotatorClient(
    credentials=credentials
)


def recognize_landmark_google(image):

    content = image.read()

    vision_image = vision.Image(
        content=content
    )

    response = client.landmark_detection(
        image=vision_image
    )

    landmarks = response.landmark_annotations

    if not landmarks:
        return {
            "landmark": "Unknown",
            "confidence": 0,
            "locations": [],
            "source": "google",
        }

    landmark = landmarks[0]

    return {
        "landmark": landmark.description,
        "confidence": round(
            landmark.score * 100,
            2,
        ),
        "locations": _locations(
            landmark
        ),
        "source": "google",
    }


def recognize_landmark(image):

    google_result = (
        recognize_landmark_google(
            image
        )
    )

    print(
        "Google Result:",
        google_result
    )

    if (
        google_result["landmark"]
        != "Unknown"
        and google_result["confidence"] >= 60
    ):
        return google_result

    try:

        image.seek(0)

        print(
            "Trying Qwen-VL fallback..."
        )

        qwen_result = (
            recognize_landmark_qwen(
                image
            )
        )

        print(
            "Qwen Result:",
            qwen_result
        )

        if (
            qwen_result["landmark"]
            and qwen_result["landmark"]
            != "Unknown"
        ):
            return qwen_result

    except Exception as exc:

        print(
            "Qwen fallback failed:",
            exc,
        )

    return google_result


def _locations(landmark):

    points = []

    for location in (
        getattr(
            landmark,
            "locations",
            None,
        )
        or []
    ):

        lat_lng = getattr(
            location,
            "lat_lng",
            None,
        )

        if lat_lng is None:
            continue

        latitude = getattr(
            lat_lng,
            "latitude",
            None,
        )

        longitude = getattr(
            lat_lng,
            "longitude",
            None,
        )

        if (
            latitude is None
            or longitude is None
        ):
            continue

        points.append(
            {
                "latitude": latitude,
                "longitude": longitude,
            }
        )

    return points