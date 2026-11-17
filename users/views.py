from django.conf import settings
from django.shortcuts import render
from .serializers import PasswordResetRequestSerializer, PasswordResetConfirmSerializer
from rest_framework import status
from rest_framework.response import Response

# Create your views here.
from rest_framework import generics, permissions
from django.contrib.auth import get_user_model
from .serializers import RegisterSerializer, UserProfileSerializer

User = get_user_model()

# 1. Registration Endpoint (Anyone can access this)
class RegisterView(generics.CreateAPIView):
    queryset = User.objects.all()
    permission_classes = (permissions.AllowAny,) 
    serializer_class = RegisterSerializer

# 2. Profile Endpoint (ONLY authenticated users with a valid JWT can access)
class UserProfileView(generics.RetrieveUpdateAPIView):
    serializer_class = UserProfileSerializer
    permission_classes = (permissions.IsAuthenticated,) 

    def get_object(self):
        # Magic happens here: self.request.user is automatically populated 
        # by the JWT token the Flutter app sends in the header!
        return self.request.user 
    
class PasswordResetRequestView(generics.GenericAPIView):
    permission_classes = (permissions.AllowAny,)
    serializer_class = PasswordResetRequestSerializer

    def post(self, request):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        reset_link = serializer.save()

        # Same message whether or not the email exists.
        # While debugging, also return the reset fields so the app can open
        # the new-password screen. Unknown emails still get no uid or token.
        payload = {
            "message": "If an account exists for that email, a reset link has been sent.",
        }
        if settings.DEBUG and reset_link:
            parts = reset_link.rstrip("/").split("/")
            payload["uid"] = parts[-2]
            payload["token"] = parts[-1]
        return Response(payload, status=status.HTTP_200_OK)

class PasswordResetConfirmView(generics.GenericAPIView):
    permission_classes = (permissions.AllowAny,)
    serializer_class = PasswordResetConfirmSerializer

    def post(self, request, uid, token):
        # We pass uid and token from the URL into the serializer
        data = request.data.copy()
        data['uid'] = uid
        data['token'] = token
        
        serializer = self.get_serializer(data=data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        
        return Response(
            {"message": "Password has been successfully reset!"}, 
            status=status.HTTP_200_OK
        )