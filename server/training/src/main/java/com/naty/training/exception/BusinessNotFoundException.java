package com.naty.training.exception;

import java.util.UUID;

public class BusinessNotFoundException extends RuntimeException {

    public BusinessNotFoundException() { super("Business Not Found");}

    public BusinessNotFoundException(UUID id) { super("Business Not Found With ID: " + id); }
}
