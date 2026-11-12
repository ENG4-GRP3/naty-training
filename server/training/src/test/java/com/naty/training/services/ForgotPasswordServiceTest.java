package com.naty.training.services;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.LocalDateTime;
import java.util.Optional;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.server.ResponseStatusException;

import com.naty.training.dto.ChangePasswordForgottenRequest;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.models.Security.ForgotPassword;
import com.naty.training.repository.ForgotPasswordRepository;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;

@ExtendWith(MockitoExtension.class)
class ForgotPasswordServiceTest {

    @Mock
    private UserRepository userRepository;

    @Mock
    private UsersRepository usersRepository;

    @Mock
    private ForgotPasswordRepository forgotPasswordRepository;

    @Mock
    private PasswordEncoder passwordEncoder;

    @InjectMocks
    private ForgotPasswordService service;

    private User person;
    private Users account;

    @BeforeEach
    void setUp() {
        person = new User();
        person.setId(UUID.randomUUID());
        person.setEmail("user@example.com");

        account = new Users();
        account.setId(42L);
        account.setId_person(person.getId());
    }

    @Test
    void changePasswordStoresEncodedPasswordOnLoginAccountOnly() {
        ForgotPassword otp = ForgotPassword.builder()
                .otp(123456)
                .expirationTime(LocalDateTime.now().plusMinutes(5))
                .user(person)
                .build();
        when(userRepository.findByEmail(person.getEmail())).thenReturn(person);
        when(forgotPasswordRepository.findByOtpAndUser(123456, person)).thenReturn(Optional.of(otp));
        when(usersRepository.findByIdPerson(person.getId())).thenReturn(account);
        when(passwordEncoder.encode("new-password")).thenReturn("encoded-password");

        service.changePassword(
                new ChangePasswordForgottenRequest("new-password", "new-password"),
                123456,
                person.getEmail());

        ArgumentCaptor<Users> savedAccount = ArgumentCaptor.forClass(Users.class);
        verify(usersRepository).save(savedAccount.capture());
        assertEquals("encoded-password", savedAccount.getValue().getPassword());
        assertEquals(person.getId(), savedAccount.getValue().getId_person());
        verify(passwordEncoder).encode("new-password");
        verify(userRepository, never()).save(any(User.class));
    }

    @Test
    void changePasswordRejectsAccountWithoutLinkedLogin() {
        ForgotPassword otp = ForgotPassword.builder()
                .otp(123456)
                .expirationTime(LocalDateTime.now().plusMinutes(5))
                .user(person)
                .build();
        when(userRepository.findByEmail(person.getEmail())).thenReturn(person);
        when(forgotPasswordRepository.findByOtpAndUser(123456, person)).thenReturn(Optional.of(otp));
        when(usersRepository.findByIdPerson(person.getId())).thenReturn(null);

        assertThrows(ResponseStatusException.class, () -> service.changePassword(
                new ChangePasswordForgottenRequest("new-password", "new-password"),
                123456,
                person.getEmail()));

        verify(usersRepository, never()).save(any(Users.class));
        verify(passwordEncoder, never()).encode(any(String.class));
    }
}
