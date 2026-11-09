package com.naty.training.services;

import java.time.LocalDateTime;
import java.util.Random;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import com.naty.training.dto.ChangePasswordForgottenRequest;
import com.naty.training.models.User;
import com.naty.training.models.Users;
import com.naty.training.models.Security.ForgotPassword;
import com.naty.training.repository.ForgotPasswordRepository;
import com.naty.training.repository.UserRepository;
import com.naty.training.repository.UsersRepository;

@Service 
public class ForgotPasswordService {

    private final UserRepository userRepository;
    private final UsersRepository usersRepository;
    private final ForgotPasswordRepository forgotPasswordRepository;
    private final PasswordEncoder passwordEncoder;

    public ForgotPasswordService(UserRepository userRepository, UsersRepository usersRepository,
            ForgotPasswordRepository forgotPasswordRepository, PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.usersRepository = usersRepository;
        this.forgotPasswordRepository = forgotPasswordRepository;
        this.passwordEncoder = passwordEncoder;
    }

    public Integer generateOTP() {
        Random random = new Random();
        return random.nextInt(100_000, 999_999); // Generates a random 6-digit OTP
    }

    public ResponseEntity<String> verifyOtp(Integer otp, String email) {
        User user = userRepository.findByEmail(email);

        if (user == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Usuário não encontrado.");
        }

        ForgotPassword forgotPassword = forgotPasswordRepository.findByOtpAndUser(otp, user)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "OTP inválido ou expirado."));

        if (forgotPassword.getExpirationTime().isBefore(LocalDateTime.now())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "OTP expirado.");
        }

        return ResponseEntity.ok("OTP verificado com sucesso.");
    }
    
    public ResponseEntity<String> changePassword(ChangePasswordForgottenRequest request, Integer otp, String email) {      
        verifyOtp(otp, email);

        if (request == null || request.password() == null || request.confirmPassword() == null) {
            throw new IllegalArgumentException("Informe e confirme a nova senha.");
        }

        if (!request.password().equals(request.confirmPassword())) {
            throw new IllegalArgumentException("As senhas não coincidem.");
        }

        if (request.password().isBlank() || request.password().length() < 8) {
            throw new IllegalArgumentException("A senha deve ter pelo menos 8 caracteres.");
        }

        User person = userRepository.findByEmail(email);
        Users account = usersRepository.findByIdPerson(person.getId());
        if (account == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Conta de usuário não encontrada.");
        }
        account.setPassword(passwordEncoder.encode(request.password()));
        usersRepository.save(account);

        return ResponseEntity.ok("Senha alterada com sucesso.");
    }
}
