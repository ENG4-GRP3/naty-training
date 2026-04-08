package com.naty.training.exception;

import java.util.UUID;

public class DepartmentNotFoundException extends RuntimeException {

    public DepartmentNotFoundException() {
        super("Department Not Found");
    }

    public DepartmentNotFoundException(UUID id) { super("Department Not Found With ID: " + id); }
}
