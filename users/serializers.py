from rest_framework import serializers
from django.contrib.auth import get_user_model
from django.contrib.auth.tokens import default_token_generator
from django.utils.http import urlsafe_base64_encode, urlsafe_base64_decode
from django.utils.encoding import force_bytes, force_str
from django.conf import settings
from django.core.mail import send_mail

User = get_user_model()

class RegisterSerializer(serializers.ModelSerializer):
    # write_only=True ensures the password is never sent back in the response
    password = serializers.CharField(write_only=True, min_length=8)

    class Meta:
        model = User
        fields = ('username', 'email', 'password', 'first_name', 'last_name', 'phone_number')

    def create(self, validated_data):
        # This is CRUCIAL: it uses Django's built-in secure password hashing!
        user = User.objects.create_user(
            username=validated_data['username'],
            email=validated_data.get('email', ''),
            password=validated_data['password'],
            first_name=validated_data.get('first_name', ''),
            last_name=validated_data.get('last_name', ''),
            phone_number=validated_data.get('phone_number', ''),  # e.g. +27 number
        )
        return user

class UserProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        # We include avatar here so Flutter can see the image URL
        fields = ('id', 'username', 'email', 'first_name', 'last_name', 'bio', 'avatar', 'phone_number')
        # Prevent users from changing their core identity via the profile update endpoint
        read_only_fields = ('id', 'username', 'email') 
        
class PasswordResetRequestSerializer(serializers.Serializer):
    email = serializers.EmailField()

    def save(self):
        """Email a reset link if the address belongs to an account.

        The public message is the same either way. Returns the link (or None
        when no account matched). The view includes uid and token in the
        response only while DEBUG is on, so the app can open the reset screen.
        """
        email = self.validated_data['email']
        user = User.objects.filter(email__iexact=email, is_active=True).first()
        if user is None:
            return None

        token = default_token_generator.make_token(user)
        uid = urlsafe_base64_encode(force_bytes(user.pk))
        reset_link = f"{settings.PASSWORD_RESET_URL.rstrip('/')}/{uid}/{token}/"

        send_mail(
            subject="Reset your MyGuide password",
            message=f"Use this link to reset your password:\n\n{reset_link}\n\n"
                    "If you did not ask for this, you can ignore this email.",
            from_email=settings.DEFAULT_FROM_EMAIL,
            recipient_list=[user.email],
        )
        return reset_link

class PasswordResetConfirmSerializer(serializers.Serializer):
    uid = serializers.CharField()
    token = serializers.CharField()
    new_password = serializers.CharField(min_length=8, write_only=True)

    def validate(self, data):
        try:
            user_id = force_str(urlsafe_base64_decode(data['uid']))
            user = User.objects.get(pk=user_id)
        except (TypeError, ValueError, OverflowError, User.DoesNotExist):
            raise serializers.ValidationError("Invalid user ID.")

        if not default_token_generator.check_token(user, data['token']):
            raise serializers.ValidationError("Invalid or expired token.")
            
        return data

    def save(self):
        user_id = force_str(urlsafe_base64_decode(self.validated_data['uid']))
        user = User.objects.get(pk=user_id)
        user.set_password(self.validated_data['new_password'])
        user.save()
        return user