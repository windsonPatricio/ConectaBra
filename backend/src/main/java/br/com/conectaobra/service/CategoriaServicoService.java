package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.CategoriaServico;
import br.com.conectaobra.repository.CategoriaServicoRepository;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
public class CategoriaServicoService {

    private final CategoriaServicoRepository repository;

    public CategoriaServicoService(
            CategoriaServicoRepository repository) {
        this.repository = repository;
    }

    @Transactional
    public CategoriaServico cadastrar(String nome, String descricao) {

        if (nome == null || nome.isBlank()) {
            throw new IllegalArgumentException(
                    "O nome da categoria é obrigatório."
            );
        }

        String nomeNormalizado = nome.trim();

        if (repository.existsByNomeIgnoreCase(nomeNormalizado)) {
            throw new IllegalStateException(
                    "Já existe uma categoria com esse nome."
            );
        }

        CategoriaServico categoria =
                new CategoriaServico(nomeNormalizado, descricao);

        return repository.save(categoria);
    }

    @Transactional(readOnly = true)
    public List<CategoriaServico> listarAtivas() {
        return repository.findByAtivaTrueOrderByNomeAsc();
    }

    @Transactional(readOnly = true)
    public CategoriaServico buscarPorId(UUID id) {
        return repository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException(
                        "Categoria não encontrada."
                ));
    }

    @Transactional
    public CategoriaServico alterarSituacao(
            UUID id, boolean ativa) {

        CategoriaServico categoria = buscarPorId(id);

        categoria.setAtiva(ativa);

        return repository.save(categoria);
    }
}
