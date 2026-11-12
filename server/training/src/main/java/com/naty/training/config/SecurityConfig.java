package com.naty.training.config;

import java.util.HashMap;
import java.util.Map;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.password.DelegatingPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.crypto.password.Pbkdf2PasswordEncoder;
import org.springframework.security.crypto.password.Pbkdf2PasswordEncoder.SecretKeyFactoryAlgorithm;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.HttpStatusEntryPoint;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.http.HttpStatus;

import com.naty.training.securityJwt.JwtTokenFilter;
import com.naty.training.securityJwt.JwtTokenProvider;

@EnableWebSecurity
@Configuration
public class SecurityConfig {

        @Autowired
        private JwtTokenProvider tokenProvider;

        @Bean
        JwtTokenFilter jwtTokenFilter() {
                return new JwtTokenFilter(tokenProvider);
        }

        @Bean
        PasswordEncoder passwordEncoder() {

                return new Pbkdf2PasswordEncoder(
                                "",
                                8,
                                185000,
                                SecretKeyFactoryAlgorithm.PBKDF2WithHmacSHA256);
        }

        @Bean
        AuthenticationManager authenticationManager(AuthenticationConfiguration authenticationConfiguration)
                        throws Exception {
                return authenticationConfiguration.getAuthenticationManager();
        }

        @Bean
        SecurityFilterChain securityFilterChain(HttpSecurity http, JwtTokenFilter jwtTokenFilter) throws Exception {
                return http
                                .httpBasic(httpBasic -> httpBasic.disable())
                                .csrf(AbstractHttpConfigurer::disable)
                                .sessionManagement(session -> session
                                                .sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                                .authorizeHttpRequests(authorizeHttpRequests -> authorizeHttpRequests
                                                .requestMatchers(
                                                                "/auth/signin",
                                                                "/auth/google",
                                                                "/auth/refresh/**",
                                                                "/swagger-ui/**",
                                                                "/v3/api-docs/**",
                                                                "/v3/api-docs",
                                                                "/error",
                                                                "/forgotPassword/**",
                                                                "/forgotPassword/verifyMail/**",
                                                                "/forgotPassword/verifyOtp/**",
                                                                "/forgotPassword/password/**")
                                                .permitAll()
                                                .requestMatchers("/users").permitAll()
                                                .requestMatchers("/forgotPassword/**").permitAll()
                                                .requestMatchers("/forgotPassword/verifyMail/**").permitAll()
                                                .requestMatchers("/forgotPassword/verifyOtp/**").permitAll()
                                                .requestMatchers("/forgotPassword/password/**").permitAll()
                                                .anyRequest().authenticated())
                                // Missing/expired token -> 401 (so the SPA can refresh); role failures stay
                                // 403.
                                .exceptionHandling(exceptions -> exceptions
                                                .authenticationEntryPoint(
                                                                new HttpStatusEntryPoint(HttpStatus.UNAUTHORIZED)))
                                .addFilterBefore(jwtTokenFilter, UsernamePasswordAuthenticationFilter.class)
                                .cors(cors -> cors.configure(http))
                                .build();
        }
}
