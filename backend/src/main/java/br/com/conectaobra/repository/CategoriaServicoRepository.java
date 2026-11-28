package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.CategoriaServico;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface CategoriaServicoRepository
        extends JpaRepository<CategoriaServico, UUID> {

    List<CategoriaServico> findByAtivaTrueOrderByNomeAsc();

    Optional<CategoriaServico> findByNomeIgnoreCase(String nome);

    boolean existsByNomeIgnoreCase(String nome);

}