package com.naty.training.controllers;

import java.time.LocalDateTime;
import java.util.Random;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PathVariable;

import com.naty.training.repository.ForgotPasswordRepository;
import com.naty.training.repository.UserRepository;
import com.naty.training.services.EmailService;
import com.naty.training.models.User;
import com.naty.training.models.Security.ForgotPassword;
import com.naty.training.dto.MailBody;

import org.springframework.web.bind.annotation.RequestBody;

import com.naty.training.dto.ChangePasswordForgottenRequest;
import com.naty.training.services.ForgotPasswordService;


@RestController
@RequestMapping("/forgotPassword")
public class ForgotPasswordController {

    private final EmailService emailService;
    private final ForgotPasswordService forgotPasswordService;
    private final UserRepository userRepository;
    private final ForgotPasswordRepository forgotPasswordRepository;
    

    public ForgotPasswordController(EmailService emailService, ForgotPasswordService forgotPasswordService, UserRepository userRepository, ForgotPasswordRepository forgotPasswordRepository) {
        this.emailService = emailService;
        this.forgotPasswordService = forgotPasswordService;
        this.userRepository = userRepository;
        this.forgotPasswordRepository = forgotPasswordRepository;
    }

    @PostMapping("/verifyMail/{email}")
    public ResponseEntity<String> verifyEmail(@PathVariable String email) {
        User user = userRepository.findByEmail(email);

        if (user == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Usuário não encontrado.");
        }

        int otp = forgotPasswordService.generateOTP();

        MailBody mailBody;
        mailBody = MailBody.builder()
                .to(email)
                .subject("Resetar Senha")
                .text("Esse é o código para resetar sua senha: " + otp)
                .build();

        ForgotPassword forgotPassword = ForgotPassword.builder()
                .otp(otp)
                .expirationTime(LocalDateTime.now().plusMinutes(5)) // Set expiration time to 5 min
                .user(user)
                .build();

        emailService.sendEmail(mailBody);

        forgotPasswordRepository.save(forgotPassword);
        
        return ResponseEntity.ok("Email enviado com sucesso.");
    }

    @PostMapping("/verifyOtp/{otp}/{email}")
    public ResponseEntity<String> verifyOtp(@PathVariable Integer otp, @PathVariable String email) {
        return forgotPasswordService.verifyOtp(otp, email);
    }

    @PostMapping("/password/{otp}/{email}")
    public ResponseEntity<String> changePassword(@RequestBody ChangePasswordForgottenRequest request, @PathVariable Integer otp, @PathVariable String email) {
        return forgotPasswordService.changePassword(request, otp, email);
    }
}
