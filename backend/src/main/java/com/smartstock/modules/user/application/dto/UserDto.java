package com.smartstock.modules.user.application.dto;

import java.time.Instant;
import java.util.UUID;

public record UserDto(
    UUID id,
    String email,
    String fullName,
    String phone,
    String role,
    String avatarUrl,
    boolean emailVerified,
    Instant createdAt,
    Instant lastLoginAt
) {}
