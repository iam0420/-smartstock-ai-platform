package com.smartstock.common.exception;

import lombok.Getter;

@Getter
public class ExternalServiceException extends RuntimeException {
    private final String serviceName;

    public ExternalServiceException(String serviceName, String message) {
        super(message);
        this.serviceName = serviceName;
    }

    public ExternalServiceException(String serviceName, String message, Throwable cause) {
        super(message, cause);
        this.serviceName = serviceName;
    }
}
