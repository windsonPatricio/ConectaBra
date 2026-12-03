
package br.com.conectaobra.controller;

import br.com.conectaobra.dto.RedefinirSenhaRequest;
import br.com.conectaobra.dto.SolicitarRecuperacaoSenhaRequest;
import br.com.conectaobra.service.RecuperacaoSenhaService;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/auth/recuperacao-senha")
public class RecuperacaoSenhaController {

    private final RecuperacaoSenhaService recuperacaoService;

    public RecuperacaoSenhaController(
            RecuperacaoSenhaService recuperacaoService) {
        this.recuperacaoService = recuperacaoService;
    }

    @PostMapping("/solicitar")
    public ResponseEntity<Map<String, String>> solicitar(
            @Valid @RequestBody SolicitarRecuperacaoSenhaRequest request) {

        recuperacaoService.solicitar(request);

        return ResponseEntity.ok(
                Map.of(
                        "mensagem",
                        "Se o e-mail estiver cadastrado, você receberá um código de recuperação."
                )
        );
    }

    @PostMapping("/redefinir")
    public ResponseEntity<Map<String, String>> redefinir(
            @Valid @RequestBody RedefinirSenhaRequest request) {

        boolean sucesso = recuperacaoService.redefinir(request);

        if (!sucesso) {
            return ResponseEntity
                    .status(HttpStatus.BAD_REQUEST)
                    .body(
                            Map.of(
                                    "mensagem",
                                    "Código inválido ou expirado. Solicite uma nova recuperação."
                            )
                    );
        }

        return ResponseEntity.ok(
                Map.of(
                        "mensagem",
                        "Senha alterada com sucesso."
                )
        );
    }
}