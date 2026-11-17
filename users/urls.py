from django.urls import path
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
from .views import RegisterView, UserProfileView
from .views import PasswordResetRequestView, PasswordResetConfirmView

urlpatterns = [
    # --- AUTHENTICATION ---
    # Login: Returns access and refresh tokens
    path('api/token/', TokenObtainPairView.as_view(), name='token_obtain_pair'),
    # Refresh: Gets a new access token when the old one expires
    path('api/token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),
    
    # Register: Creates a new user
    path('api/auth/register/', RegisterView.as_view(), name='auth_register'),
    
    # --- PROFILE ---
    # Get or Update current user's profile
    path('api/users/me/', UserProfileView.as_view(), name='user_profile'),
    #forgot password
    path('api/auth/forgot-password/', PasswordResetRequestView.as_view(), name='password_reset'),
    path('api/auth/reset-password/<str:uid>/<str:token>/', PasswordResetConfirmView.as_view(), name='password_reset_confirm'),
]