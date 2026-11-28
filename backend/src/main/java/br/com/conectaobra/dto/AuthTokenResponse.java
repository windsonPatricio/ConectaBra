
package br.com.conectaobra.dto;

public record AuthTokenResponse(
    String accessToken,
    String tokenType,
    long expiresInSeconds
) {}
