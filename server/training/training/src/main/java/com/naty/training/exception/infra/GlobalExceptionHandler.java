package com.naty.training.exception.infra;

import com.naty.training.exception.*;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler(BusinessException.class)
    public ResponseEntity<GlobalErrorMessage> businessException(BusinessException exception) {
        GlobalErrorMessage threatResponse = GlobalErrorMessage.builder()
                .status(HttpStatus.BAD_REQUEST)
                .message(exception.getMessage())
                .timestamp(java.time.LocalDateTime.now().toString())
                .build();

        return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(threatResponse);
    }

    @ExceptionHandler(BusinessNotFoundException.class)
    public ResponseEntity<GlobalErrorMessage> businessNotFoundException(BusinessNotFoundException exception) {
        GlobalErrorMessage threatResponse = GlobalErrorMessage.builder()
                .status(HttpStatus.NOT_FOUND)
                .message(exception.getMessage())
                .timestamp(java.time.LocalDateTime.now().toString())
                .build();

        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(threatResponse);
    }

    @ExceptionHandler(DepartmentNotFoundException.class)
    public ResponseEntity<GlobalErrorMessage> departmentNotFoundException(DepartmentNotFoundException exception) {
        GlobalErrorMessage threatResponse = GlobalErrorMessage.builder()
                .status(HttpStatus.NOT_FOUND)
                .message(exception.getMessage())
                .timestamp(java.time.LocalDateTime.now().toString())
                .build();

        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(threatResponse);
    }

    @ExceptionHandler(StepNotFoundException.class)
    public ResponseEntity<GlobalErrorMessage> stepNotFoundHandler(StepNotFoundException exception) {
        GlobalErrorMessage threatResponse = GlobalErrorMessage.builder()
                .status(HttpStatus.NOT_FOUND)
                .message(exception.getMessage())
                .timestamp(java.time.LocalDateTime.now().toString())
                .build();

        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(threatResponse);
    }

    @ExceptionHandler(TaskNotFoundException.class)
    public ResponseEntity<GlobalErrorMessage> taskNotFoundHandler(TaskNotFoundException exception) {
        GlobalErrorMessage threatResponse = GlobalErrorMessage.builder()
                .status(HttpStatus.NOT_FOUND)
                .message(exception.getMessage())
                .timestamp(java.time.LocalDateTime.now().toString())
                .build();

        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(threatResponse);
    }

    @ExceptionHandler(UserNotFoundException.class)
    public ResponseEntity<GlobalErrorMessage> userNotFoundHandler(UserNotFoundException exception) {
        GlobalErrorMessage threatResponse = GlobalErrorMessage.builder()
                .status(HttpStatus.NOT_FOUND)
                .message(exception.getMessage())
                .timestamp(java.time.LocalDateTime.now().toString())
                .build();

        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(threatResponse);
    }

}
