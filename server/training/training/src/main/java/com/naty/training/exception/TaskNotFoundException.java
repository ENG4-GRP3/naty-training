package com.naty.training.exception;

import java.util.UUID;

public class TaskNotFoundException extends RuntimeException {

    public TaskNotFoundException() {
        super("Task Not Found");
    }

    public TaskNotFoundException(UUID id) { super("Task Not Found With ID: " + id);}
}
