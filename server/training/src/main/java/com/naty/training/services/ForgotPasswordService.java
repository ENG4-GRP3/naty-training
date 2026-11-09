package com.naty.training.services;

import java.time.LocalDateTime;
import java.util.Random;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import com.naty.training.dto.ChangePasswordForgottenRequest;
import com.naty.training.models.User;
import com.naty.training.models.Security.ForgotPassword;
import com.naty.training.repository.ForgotPasswordRepository;
import com.naty.training.repository.UserRepository;

@Service 
public class ForgotPasswordService {

    UserService userService;
    UserRepository userRepository;
    ForgotPasswordRepository forgotPasswordRepository;

    public ForgotPasswordService(UserService userService, UserRepository userRepository, ForgotPasswordRepository forgotPasswordRepository) {
        this.userService = userService;
        this.userRepository = userRepository;
        this.forgotPasswordRepository = forgotPasswordRepository;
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
        if(verifyOtp(otp, email).getStatusCode() != HttpStatus.OK) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "OTP inválido ou expirado.");
        }

        if (!request.password().equals(request.confirmPassword())) {
            throw new IllegalArgumentException("As senhas não coincidem.");
        }

        if (request.password().length() < 8) {
            throw new IllegalArgumentException("A senha deve ter pelo menos 8 caracteres.");
        }

        User user = userRepository.findByEmail(email);
        user.setPassword(request.password());

        userService.updateUser(user.getId(), user);

        return ResponseEntity.ok("Senha alterada com sucesso.");
    }
}
