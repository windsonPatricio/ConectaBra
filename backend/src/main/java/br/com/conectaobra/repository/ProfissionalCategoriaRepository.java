package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.ProfissionalCategoria;
import br.com.conectaobra.domain.entity.ProfissionalCategoriaId;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface ProfissionalCategoriaRepository
        extends JpaRepository<ProfissionalCategoria, ProfissionalCategoriaId> {

    List<ProfissionalCategoria> findByProfissional_Id(
            UUID profissionalId
    );

    List<ProfissionalCategoria> findByCategoria_Id(
            UUID categoriaId
    );

    boolean existsByProfissional_IdAndCategoria_Id(
            UUID profissionalId,
            UUID categoriaId
    );
}