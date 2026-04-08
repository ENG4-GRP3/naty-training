package com.naty.training.exception;

public class BusinessException extends RuntimeException {

    public BusinessException() {}

    public BusinessException(String message) {
        super(message);
    }
}
