package br.com.conectaobra.controller;

import br.com.conectaobra.dto.PerfilProfissionalResponse;
import br.com.conectaobra.service.ProfissionalPerfilService;

import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.UUID;

@RestController
@RequestMapping("/api/perfil-profissional")
public class FotoPerfilController {

    private final ProfissionalPerfilService service;

    public FotoPerfilController(
            ProfissionalPerfilService service) {
        this.service = service;
    }

    @PostMapping(
            value = "/me/foto",
            consumes = MediaType.MULTIPART_FORM_DATA_VALUE
    )
    public ResponseEntity<PerfilProfissionalResponse> enviarFoto(
            @AuthenticationPrincipal Jwt jwt,
            @RequestParam("arquivo") MultipartFile arquivo) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        return ResponseEntity.ok(
                service.atualizarFoto(usuarioId, arquivo)
        );
    }
}