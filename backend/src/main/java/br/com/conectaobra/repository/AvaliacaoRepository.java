package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.Avaliacao;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;
import java.util.UUID;

public interface AvaliacaoRepository
        extends JpaRepository<Avaliacao, UUID> {

    Optional<Avaliacao> findBySolicitacao_Id(UUID solicitacaoId);

    boolean existsBySolicitacao_Id(UUID solicitacaoId);

    Page<Avaliacao> findByProfissional_IdAndVisivelTrue(
            UUID profissionalId,
            Pageable pageable
    );

    long countByProfissional_IdAndVisivelTrue(UUID profissionalId);

    @Query("""
            SELECT AVG(a.nota)
            FROM Avaliacao a
            WHERE a.profissional.id = :profissionalId
            AND a.visivel = true
            """)
    Double calcularMediaPorProfissional(
            @Param("profissionalId") UUID profissionalId
    );

    Page<Avaliacao> findByVisivel(
        Boolean visivel,
        Pageable pageable
    );
}