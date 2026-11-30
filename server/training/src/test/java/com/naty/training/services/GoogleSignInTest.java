package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.Mock;
import org.mockito.MockitoAnnotations;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.test.util.ReflectionTestUtils;

import com.google.api.client.googleapis.auth.oauth2.GoogleIdToken;
import com.google.api.client.googleapis.auth.oauth2.GoogleIdTokenVerifier;
import com.naty.training.models.Permission;
import com.naty.training.models.Users;
import com.naty.training.models.Security.Token;
import com.naty.training.repository.UsersRepository;
import com.naty.training.securityJwt.JwtTokenProvider;

class GoogleSignInTest {

    @Mock
    private GoogleIdTokenVerifier googleIdTokenVerifier;

    @Mock
    private GoogleAccountService googleAccountService;

    @Mock
    private UsersRepository usersRepository;

    @Mock
    private JwtTokenProvider tokenProvider;

    @Mock
    private GoogleIdToken idToken;

    @Mock
    private GoogleIdToken.Payload payload;

    private AuthService authService;

    @BeforeEach
    void setUp() {
        MockitoAnnotations.openMocks(this);
        authService = new AuthService();
        ReflectionTestUtils.setField(authService, "googleIdTokenVerifier", googleIdTokenVerifier);
        ReflectionTestUtils.setField(authService, "googleAccountService", googleAccountService);
        ReflectionTestUtils.setField(authService, "repository", usersRepository);
        ReflectionTestUtils.setField(authService, "tokenProvider", tokenProvider);
        ReflectionTestUtils.setField(authService, "googleClientId", "web-client-id");
    }

    @Test
    void verifiesGoogleIdentityThenIssuesApplicationToken() throws Exception {
        Permission role = new Permission();
        role.setDescription("COMMMON_USER");
        Users user = new Users();
        user.setUserName("person@example.com");
        user.setEnabled(true);
        user.setAccountNonExpired(true);
        user.setAccountNonLocked(true);
        user.setCredentialsNonExpired(true);
        user.setPermissions(List.of(role));
        Token expectedToken = new Token();

        when(googleIdTokenVerifier.verify("google-credential")).thenReturn(idToken);
        when(idToken.getPayload()).thenReturn(payload);
        when(payload.getEmail()).thenReturn("Person@Example.com");
        when(payload.getSubject()).thenReturn("google-sub");
        when(payload.getEmailVerified()).thenReturn(true);
        when(payload.get("name")).thenReturn("Example Person");
        when(googleAccountService.findOrCreate(
                "person@example.com",
                "Example Person",
                "google-sub")).thenReturn(user);
        when(tokenProvider.createAccessToken("person@example.com", List.of("COMMMON_USER")))
                .thenReturn(expectedToken);

        assertSame(expectedToken, authService.signinWithGoogle("google-credential"));
    }

    @Test
    void rejectsUnverifiedEmailWithoutCreatingAnAccount() throws Exception {
        when(googleIdTokenVerifier.verify("google-credential")).thenReturn(idToken);
        when(idToken.getPayload()).thenReturn(payload);
        when(payload.getEmail()).thenReturn("person@example.com");
        when(payload.getSubject()).thenReturn("google-sub");
        when(payload.getEmailVerified()).thenReturn(false);

        assertThrows(
                BadCredentialsException.class,
                () -> authService.signinWithGoogle("google-credential"));
        verifyNoInteractions(googleAccountService);
    }
}
