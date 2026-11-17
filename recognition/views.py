from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from recognition.serializers import (
    ImageUploadSerializer,
    LandmarkChatRequestSerializer,
    LandmarkGuideRequestSerializer,
)
from recognition.services.qwen import (
    QwenError,
    QwenUnavailable,
    ask_qwen,
    ask_qwen_chat,
    mock_chat_reply,
)
from recognition.services.vision import recognize_landmark


class RecognizeLandmarkView(APIView):
    """Google Cloud Vision landmark detection. Open so the camera can call it."""

    authentication_classes = []
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = ImageUploadSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(
                {"success": False, "errors": serializer.errors},
                status=status.HTTP_400_BAD_REQUEST,
            )

        result = recognize_landmark(serializer.validated_data["image"])
        return Response(
            {"success": True, "result": result},
            status=status.HTTP_200_OK,
        )


class TouristGuideView(APIView):
    """Turn a Vision result into a local Qwen visitor briefing."""

    authentication_classes = []
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = LandmarkGuideRequestSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(
                {"success": False, "errors": serializer.errors},
                status=status.HTTP_400_BAD_REQUEST,
            )

        landmark_result = serializer.validated_data
        try:
            briefing = ask_qwen(landmark_result)
        except QwenUnavailable as exc:
            return Response(
                {"success": False, "errors": {"qwen": [str(exc)]}},
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )
        except QwenError as exc:
            return Response(
                {"success": False, "errors": {"qwen": [str(exc)]}},
                status=status.HTTP_502_BAD_GATEWAY,
            )

        return Response(
            {
                "success": True,
                "source": landmark_result,
                "model": briefing["model"],
                "parsed": briefing["parsed"],
                "guide": briefing["guide"],
            },
            status=status.HTTP_200_OK,
        )


class LandmarkChatView(APIView):
    """Qwen conversation about a Vision-identified place."""

    authentication_classes = []
    permission_classes = [AllowAny]

    def post(self, request):
        serializer = LandmarkChatRequestSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(
                {"success": False, "errors": serializer.errors},
                status=status.HTTP_400_BAD_REQUEST,
            )

        data = serializer.validated_data
        place = data["place"]
        message = data.get("message") or ""
        history = data.get("history") or []
        intro = bool(data.get("intro"))

        try:
            result = ask_qwen_chat(
                place=place,
                history=history,
                user_message=message,
                intro=intro,
            )
            return Response(
                {
                    "success": True,
                    "reply": result["reply"],
                    "model": result["model"],
                    "mock": False,
                },
                status=status.HTTP_200_OK,
            )
        except (QwenUnavailable, QwenError):
            return Response(
                {
                    "success": True,
                    "reply": mock_chat_reply(place, message, intro),
                    "model": None,
                    "mock": True,
                },
                status=status.HTTP_200_OK,
            )
