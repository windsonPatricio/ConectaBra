
package br.com.conectaobra.controller;

import br.com.conectaobra.dto.AdminProfissionalResponse;
import br.com.conectaobra.dto.AtualizarSituacaoProfissionalRequest;
import br.com.conectaobra.dto.HistoricoSituacaoProfissionalResponse;

import br.com.conectaobra.service.AdminProfissionalService;

import jakarta.validation.Valid;

import org.springframework.http.ResponseEntity;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;

import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/admin/profissionais")
public class AdminProfissionalController {

    private final AdminProfissionalService service;

    public AdminProfissionalController(
            AdminProfissionalService service) {
        this.service = service;
    }

    // LISTAR PROFISSIONAIS PENDENTES
    @GetMapping("/pendentes")
    public ResponseEntity<List<AdminProfissionalResponse>>
            listarPendentes() {

        return ResponseEntity.ok(
                service.listarPendentes()
        );
    }


    // LISTAR TODOS OS PROFISSIONAIS PARA CONSULTA ADMINISTRATIVA
    @GetMapping("/todos")
    public ResponseEntity<List<AdminProfissionalResponse>>
                listarTodos() {

        return ResponseEntity.ok(
                service.listarTodos()
        );
    }


    // ALTERAR SITUAÇÃO DO PROFISSIONAL
    @PatchMapping("/{id}/situacao")
    public ResponseEntity<AdminProfissionalResponse>
            alterarSituacao(
                    @PathVariable UUID id,
                    @Valid @RequestBody
                    AtualizarSituacaoProfissionalRequest request,
                    @AuthenticationPrincipal Jwt jwt) {

        UUID administradorId =
                UUID.fromString(jwt.getSubject());

        return ResponseEntity.ok(
                service.alterarSituacao(
                        id,
                        request.situacao(),
                        administradorId,
                        request.motivo()
                )
        );
    }

    // CONSULTAR HISTÓRICO DO PROFISSIONAL
    @GetMapping("/{id}/historico")
    public ResponseEntity<List<HistoricoSituacaoProfissionalResponse>>
            listarHistorico(@PathVariable UUID id) {

        return ResponseEntity.ok(
                service.listarHistorico(id)
        );
    }
}
