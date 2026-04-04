package com.naty.training.exception;

import java.util.UUID;

public class UserNotFoundException extends RuntimeException {

    public UserNotFoundException() { super("User Not Found"); }

    public UserNotFoundException(UUID id) {
        super("User Not Found With ID: " + id);
    }
}
