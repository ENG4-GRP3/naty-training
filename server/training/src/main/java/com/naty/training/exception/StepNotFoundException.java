package com.naty.training.exception;

import java.util.UUID;

public class StepNotFoundException extends RuntimeException {

    public StepNotFoundException() { super("Step Not Found"); }

    public StepNotFoundException(UUID id) {
        super("Step Not Found with ID: " + id);
    }
}
