from django.urls import path

from recognition.views import (
    LandmarkChatView,
    RecognizeLandmarkView,
    TouristGuideView,
)

urlpatterns = [
    path("recognize/", RecognizeLandmarkView.as_view(), name="recognize"),
    path("guide/", TouristGuideView.as_view(), name="tourist-guide"),
    path("chat/", LandmarkChatView.as_view(), name="landmark-chat"),
]
