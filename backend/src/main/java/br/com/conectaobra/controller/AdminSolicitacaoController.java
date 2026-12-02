
package br.com.conectaobra.controller;

import br.com.conectaobra.domain.enums.StatusSolicitacao;
import br.com.conectaobra.dto.SolicitacaoResponse;
import br.com.conectaobra.service.SolicitacaoServicoService;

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
@RequestMapping("/api/admin/solicitacoes")
public class AdminSolicitacaoController {

    private final SolicitacaoServicoService service;

    public AdminSolicitacaoController(
            SolicitacaoServicoService service) {
        this.service = service;
    }

    @GetMapping
    public ResponseEntity<Page<SolicitacaoResponse>> listar(
            @AuthenticationPrincipal Jwt jwt,

            @RequestParam(required = false)
            StatusSolicitacao status,

            @PageableDefault(
                    size = 10,
                    sort = "criadaEm",
                    direction = Sort.Direction.DESC
            )
            Pageable pageable) {

        UUID administradorId = UUID.fromString(jwt.getSubject());

        return ResponseEntity.ok(
                service.listarTodasParaAdmin(
                        administradorId,
                        status,
                        pageable
                )
        );
    }
}
