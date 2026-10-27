package com.naty.training.exception;

/** The request clashes with existing data, e.g. a duplicate login or a stale version. */
public class ConflictException extends RuntimeException {

    public ConflictException(String message) {
        super(message);
    }
}
