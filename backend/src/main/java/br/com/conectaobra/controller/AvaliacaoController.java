package br.com.conectaobra.controller;

import br.com.conectaobra.dto.*;
import br.com.conectaobra.service.AvaliacaoService;

import jakarta.validation.Valid;

import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.web.PageableDefault;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;

import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/api/avaliacoes")
public class AvaliacaoController {

    private final AvaliacaoService avaliacaoService;

    public AvaliacaoController(AvaliacaoService avaliacaoService) {
        this.avaliacaoService = avaliacaoService;
    }

    // Cliente registra uma avaliação.
    @PostMapping("/solicitacoes/{solicitacaoId}")
    public ResponseEntity<AvaliacaoResponse> criar(
            @PathVariable UUID solicitacaoId,
            @Valid @RequestBody CriarAvaliacaoRequest request,
            @AuthenticationPrincipal Jwt jwt
    ) {

        UUID clienteId = UUID.fromString(jwt.getSubject());

        AvaliacaoResponse resposta = avaliacaoService.criar(
                clienteId,
                solicitacaoId,
                request
        );

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(resposta);
    }

    @GetMapping("/solicitacoes/{solicitacaoId}")
    public ResponseEntity<StatusAvaliacaoResponse> obterStatus(
                @PathVariable UUID solicitacaoId,
                @AuthenticationPrincipal Jwt jwt
        ) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        StatusAvaliacaoResponse resposta =
                avaliacaoService.obterStatus(
                        usuarioId,
                        solicitacaoId
                );

        return ResponseEntity.ok(resposta);
        }

    // Consulta avaliações e média de um profissional.
    @GetMapping("/profissional/{profissionalId}")
    public ResponseEntity<ResumoAvaliacoesResponse> listarPorProfissional(
            @PathVariable UUID profissionalId,

            @PageableDefault(
                    size = 5,
                    sort = "criadaEm",
                    direction = Sort.Direction.DESC
            )
            Pageable pageable
    ) {

        ResumoAvaliacoesResponse resposta =
                avaliacaoService.listarPorProfissional(
                        profissionalId,
                        pageable
                );

        return ResponseEntity.ok(resposta);
    }
}