package br.com.conectaobra.controller;

import br.com.conectaobra.dto.NotificacaoResponse;
import br.com.conectaobra.service.NotificacaoService;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.web.PageableDefault;

import org.springframework.http.ResponseEntity;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;

import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/api/notificacoes")
public class NotificacaoController {

    private final NotificacaoService notificacaoService;

    public NotificacaoController(
            NotificacaoService notificacaoService
    ) {
        this.notificacaoService = notificacaoService;
    }

    // 1. Listar notificações do usuário autenticado.
    @GetMapping
    public ResponseEntity<Page<NotificacaoResponse>> listar(
            @AuthenticationPrincipal Jwt jwt,

            @PageableDefault(
                    size = 10,
                    sort = "criadaEm",
                    direction = Sort.Direction.DESC
            )
            Pageable pageable
    ) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        Page<NotificacaoResponse> resposta =
                notificacaoService.listar(
                        usuarioId,
                        pageable
                );

        return ResponseEntity.ok(resposta);
    }

    // 2. Consultar quantidade de notificações não lidas.
    @GetMapping("/nao-lidas/contagem")
    public ResponseEntity<Long> contarNaoLidas(
            @AuthenticationPrincipal Jwt jwt
    ) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        long quantidade =
                notificacaoService.contarNaoLidas(usuarioId);

        return ResponseEntity.ok(quantidade);
    }

    // 3. Marcar uma notificação como lida.
    @PatchMapping("/{id}/ler")
    public ResponseEntity<NotificacaoResponse> marcarComoLida(
            @PathVariable UUID id,
            @AuthenticationPrincipal Jwt jwt
    ) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        NotificacaoResponse resposta =
                notificacaoService.marcarComoLida(
                        usuarioId,
                        id
                );

        return ResponseEntity.ok(resposta);
    }

    // 4. Marcar todas as notificações como lidas.
    @PatchMapping("/ler-todas")
    public ResponseEntity<Void> marcarTodasComoLidas(
            @AuthenticationPrincipal Jwt jwt
    ) {

        UUID usuarioId = UUID.fromString(jwt.getSubject());

        notificacaoService.marcarTodasComoLidas(usuarioId);

        return ResponseEntity.noContent().build();
    }
}