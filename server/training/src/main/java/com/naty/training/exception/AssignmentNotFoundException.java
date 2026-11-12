package com.naty.training.exception;

import java.util.UUID;

public class AssignmentNotFoundException extends RuntimeException {

    public AssignmentNotFoundException() {
        super("Atribuição não encontrada");
    }

    public AssignmentNotFoundException(UUID id) {
        super("Atribuição não encontrada: " + id);
    }
}
