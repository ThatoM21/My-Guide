from rest_framework import serializers

from recognition.services.qwen import normalize_landmark_payload


class ImageUploadSerializer(serializers.Serializer):
    image = serializers.ImageField()


class LandmarkGuideRequestSerializer(serializers.Serializer):
    """The JSON returned by landmark recognition, or a Cloud Vision annotation."""

    def to_internal_value(self, data):
        if not isinstance(data, dict):
            raise serializers.ValidationError(
                "Expected a landmark recognition object."
            )
        try:
            return normalize_landmark_payload(data)
        except (TypeError, ValueError):
            raise serializers.ValidationError(
                "Landmark recognition data could not be read."
            )

    def validate(self, attrs):
        landmark = attrs.get("landmark", "")
        if not landmark:
            raise serializers.ValidationError(
                {"landmark": "A landmark name is required."}
            )
        if landmark.lower() == "unknown":
            raise serializers.ValidationError(
                {
                    "landmark": (
                        "No landmark was identified, so there is nothing to describe."
                    )
                }
            )
        return attrs


class LandmarkChatRequestSerializer(serializers.Serializer):
    """Follow-up chat about a recognized catalog place."""

    place = serializers.DictField()
    message = serializers.CharField(required=False, allow_blank=True, default="")
    history = serializers.ListField(
        child=serializers.DictField(),
        required=False,
        default=list,
    )
    intro = serializers.BooleanField(required=False, default=False)

    def validate_place(self, value):
        title = value.get("title") or value.get("name") or value.get("landmark")
        if not title:
            raise serializers.ValidationError(
                "place.title, place.name, or place.landmark is required."
            )
        return value

    def validate_history(self, value):
        cleaned = []
        for turn in value[-10:]:
            role = turn.get("role")
            content = turn.get("content")
            if role not in ("user", "assistant"):
                raise serializers.ValidationError(
                    "history items must use role 'user' or 'assistant'."
                )
            if content is None:
                raise serializers.ValidationError("history items need content.")
            cleaned.append({"role": role, "content": str(content)})
        return cleaned

    def validate(self, attrs):
        intro = attrs.get("intro")
        message = (attrs.get("message") or "").strip()
        if not intro and not message:
            raise serializers.ValidationError(
                {
                    "message": (
                        "Provide intro=true for the first reply, or a message for a follow-up."
                    )
                }
            )
        attrs["message"] = message
        return attrs
