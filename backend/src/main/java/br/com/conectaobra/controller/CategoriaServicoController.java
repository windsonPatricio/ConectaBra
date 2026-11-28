package br.com.conectaobra.controller;

import br.com.conectaobra.domain.entity.CategoriaServico;
import br.com.conectaobra.dto.CategoriaServicoResponse;
import br.com.conectaobra.service.CategoriaServicoService;

import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/categorias")
public class CategoriaServicoController {

    private final CategoriaServicoService service;

    public CategoriaServicoController(
            CategoriaServicoService service) {
        this.service = service;
    }

    @GetMapping
    public List<CategoriaServicoResponse> listarAtivas() {

        return service.listarAtivas()
                .stream()
                .map(this::converterParaResponse)
                .toList();
    }

    private CategoriaServicoResponse converterParaResponse(
            CategoriaServico categoria) {

        return new CategoriaServicoResponse(
                categoria.getId(),
                categoria.getNome(),
                categoria.getDescricao(),
                categoria.getAtiva()
        );
    }
}