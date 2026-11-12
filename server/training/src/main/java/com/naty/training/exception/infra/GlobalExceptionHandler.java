package com.naty.training.exception.infra;

import com.naty.training.exception.*;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.orm.ObjectOptimisticLockingFailureException;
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

    @ExceptionHandler(AssignmentNotFoundException.class)
    public ResponseEntity<GlobalErrorMessage> assignmentNotFoundHandler(AssignmentNotFoundException exception) {
        GlobalErrorMessage threatResponse = GlobalErrorMessage.builder()
                .status(HttpStatus.NOT_FOUND)
                .message(exception.getMessage())
                .timestamp(java.time.LocalDateTime.now().toString())
                .build();

        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(threatResponse);
    }

    @ExceptionHandler(ForbiddenException.class)
    public ResponseEntity<GlobalErrorMessage> forbiddenHandler(ForbiddenException exception) {
        GlobalErrorMessage threatResponse = GlobalErrorMessage.builder()
                .status(HttpStatus.FORBIDDEN)
                .message(exception.getMessage())
                .timestamp(java.time.LocalDateTime.now().toString())
                .build();

        return ResponseEntity.status(HttpStatus.FORBIDDEN).body(threatResponse);
    }

    @ExceptionHandler(ConflictException.class)
    public ResponseEntity<GlobalErrorMessage> conflictHandler(ConflictException exception) {
        return conflict(exception.getMessage());
    }

    // Unique/FK violations that slipped past the service checks would otherwise be a 500
    @ExceptionHandler(DataIntegrityViolationException.class)
    public ResponseEntity<GlobalErrorMessage> dataIntegrityHandler(DataIntegrityViolationException exception) {
        return conflict("Os dados conflitam com um registro existente");
    }

    @ExceptionHandler(ObjectOptimisticLockingFailureException.class)
    public ResponseEntity<GlobalErrorMessage> optimisticLockHandler(ObjectOptimisticLockingFailureException exception) {
        return conflict("O registro foi alterado por outra pessoa. Recarregue e tente novamente");
    }

    private ResponseEntity<GlobalErrorMessage> conflict(String message) {
        GlobalErrorMessage threatResponse = GlobalErrorMessage.builder()
                .status(HttpStatus.CONFLICT)
                .message(message)
                .timestamp(java.time.LocalDateTime.now().toString())
                .build();

        return ResponseEntity.status(HttpStatus.CONFLICT).body(threatResponse);
    }

}
