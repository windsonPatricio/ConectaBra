package br.com.conectaobra.controller;

import br.com.conectaobra.dto.AdminAvaliacaoResponse;
import br.com.conectaobra.dto.HistoricoModeracaoAvaliacaoResponse;
import br.com.conectaobra.dto.ModeracaoAvaliacaoRequest;
import br.com.conectaobra.service.AdminAvaliacaoService;
import jakarta.validation.Valid;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.web.PageableDefault;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/admin/avaliacoes")
public class AdminAvaliacaoController {

    private final AdminAvaliacaoService avaliacaoService;

    public AdminAvaliacaoController(AdminAvaliacaoService avaliacaoService) {
        this.avaliacaoService = avaliacaoService;
    }

    @GetMapping
    public ResponseEntity<Page<AdminAvaliacaoResponse>> listar(
            @AuthenticationPrincipal Jwt jwt,
            @RequestParam(required = false) Boolean visivel,
            @PageableDefault(
                    size = 10,
                    sort = "criadaEm",
                    direction = Sort.Direction.DESC
            ) Pageable pageable) {

        UUID administradorId = UUID.fromString(jwt.getSubject());

        return ResponseEntity.ok(
                avaliacaoService.listar(administradorId, visivel, pageable)
        );
    }

    @PatchMapping("/{id}/visibilidade")
    public ResponseEntity<AdminAvaliacaoResponse> moderar(
            @PathVariable UUID id,
            @Valid @RequestBody ModeracaoAvaliacaoRequest request,
            @AuthenticationPrincipal Jwt jwt) {

        UUID administradorId = UUID.fromString(jwt.getSubject());

        return ResponseEntity.ok(
                avaliacaoService.moderar(administradorId, id, request)
        );
    }

    @GetMapping("/{id}/historico")
    public ResponseEntity<List<HistoricoModeracaoAvaliacaoResponse>> listarHistorico(
            @PathVariable UUID id,
            @AuthenticationPrincipal Jwt jwt) {

        UUID administradorId = UUID.fromString(jwt.getSubject());

        return ResponseEntity.ok(
                avaliacaoService.listarHistorico(administradorId, id)
        );
    }
}