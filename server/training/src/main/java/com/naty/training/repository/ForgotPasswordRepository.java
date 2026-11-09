package com.naty.training.repository;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import com.naty.training.models.Security.ForgotPassword;
import com.naty.training.models.User;

public interface ForgotPasswordRepository extends JpaRepository<ForgotPassword, Integer> {

    @Query("SELECT f FROM ForgotPassword f WHERE f.otp = :otp AND f.user = :user")
    Optional<ForgotPassword> findByOtpAndUser(@Param("otp") Integer otp, @Param("user") User user);
    
}
