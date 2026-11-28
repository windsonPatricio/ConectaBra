package br.com.conectaobra.controller;

import br.com.conectaobra.dto.AtualizarPerfilProfissionalRequest;
import br.com.conectaobra.dto.PerfilProfissionalResponse;
import br.com.conectaobra.service.ProfissionalPerfilService;

import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/api/perfil-profissional")
public class ProfissionalPerfilController {

    private final ProfissionalPerfilService service;

    public ProfissionalPerfilController(
            ProfissionalPerfilService service) {
        this.service = service;
    }

    @GetMapping("/me")
    public ResponseEntity<PerfilProfissionalResponse> obter(
            @AuthenticationPrincipal Jwt jwt) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        return ResponseEntity.ok(service.obter(usuarioId));
    }

    @PatchMapping("/me")
    public ResponseEntity<PerfilProfissionalResponse> atualizar(
            @AuthenticationPrincipal Jwt jwt,
            @RequestBody AtualizarPerfilProfissionalRequest request) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        return ResponseEntity.ok(
                service.atualizar(usuarioId, request)
        );
    }
}