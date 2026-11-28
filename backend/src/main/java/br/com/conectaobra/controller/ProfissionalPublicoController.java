
package br.com.conectaobra.controller;

import br.com.conectaobra.dto.ProfissionalPublicoResponse;
import br.com.conectaobra.service.ProfissionalPublicoService;

import org.springframework.data.domain.Page;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import br.com.conectaobra.dto.ProfissionalPublicoDetalheResponse;
import java.util.UUID;

@RestController
@RequestMapping("/api/profissionais")
public class ProfissionalPublicoController {

    private final ProfissionalPublicoService service;

    public ProfissionalPublicoController(
            ProfissionalPublicoService service) {
        this.service = service;
    }

    @GetMapping
    public ResponseEntity<Page<ProfissionalPublicoResponse>> buscar(

            @RequestParam(required = false)
            String municipio,

            @RequestParam(required = false)
            String uf,

            @RequestParam(required = false)
            String categoria,

            @RequestParam(defaultValue = "0")
            int pagina,

            @RequestParam(defaultValue = "10")
            int tamanho) {

        return ResponseEntity.ok(
                service.buscar(
                        municipio,
                        uf,
                        categoria,
                        pagina,
                        tamanho
                )
        );
    }

    @GetMapping("/{id}")
        public ResponseEntity<ProfissionalPublicoDetalheResponse> obterDetalhe(
                @PathVariable UUID id) {

            return ResponseEntity.ok(
                    service.obterDetalhe(id)
            );
        }
}
