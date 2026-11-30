package com.naty.training.exception;

import java.util.UUID;

/** Both clients show the message as it is, so it says nothing of the id. */
public class DepartmentNotFoundException extends RuntimeException {

    public DepartmentNotFoundException() {
        super("Fila não encontrada");
    }

    public DepartmentNotFoundException(UUID id) {
        this();
    }
}
