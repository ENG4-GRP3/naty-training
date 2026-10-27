package com.naty.training.exception;

/** The caller is authenticated but their role does not allow the action (RBAC). */
public class ForbiddenException extends RuntimeException {

    public ForbiddenException() { super("Acesso negado"); }

    public ForbiddenException(String message) {
        super(message);
    }
}
