package com.naty.training.exception.infra;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.Setter;
import org.springframework.http.HttpStatus;

@AllArgsConstructor
@Getter
@Setter
@Builder
public class GlobalErrorMessage {

    private HttpStatus status;

    private String message;

    private String timestamp;
}
