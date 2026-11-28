
package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.PerfilProfissional;
import br.com.conectaobra.domain.enums.SituacaoProfissional;
import br.com.conectaobra.domain.enums.TipoUsuario;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface PerfilProfissionalRepository
        extends JpaRepository<PerfilProfissional, UUID> {

    Optional<PerfilProfissional> findByUsuario_Id(UUID usuarioId);

    boolean existsByUsuario_Id(UUID usuarioId);

    List<PerfilProfissional> findBySituacaoOrderByCriadoEmAsc(
            SituacaoProfissional situacao
    );

    @Query(
        value = """
            SELECT p
            FROM PerfilProfissional p
            JOIN p.usuario u
            WHERE p.situacao = :situacao
              AND u.ativo = true
              AND u.tipo = :tipo

            AND (
                   :municipio = ''
                    OR LOWER(p.municipio)
                    LIKE LOWER(CONCAT('%', :municipio, '%'))
                )
            AND (
                    :uf = ''
                    OR UPPER(p.uf) = UPPER(:uf)
                )
            AND (
                    :categoria = ''
            OR EXISTS (
                    SELECT pc.id
                    FROM ProfissionalCategoria pc
                    JOIN pc.categoria c
                    WHERE pc.profissional = p
                    AND c.ativa = true
                    AND LOWER(c.nome) = LOWER(:categoria)
                )
        )

            ORDER BY u.nome ASC
            """,

        countQuery = """
            SELECT COUNT(p)
            FROM PerfilProfissional p
            JOIN p.usuario u
            WHERE p.situacao = :situacao
              AND u.ativo = true
              AND u.tipo = :tipo

             AND (
                   :municipio = ''
                    OR LOWER(p.municipio)
                    LIKE LOWER(CONCAT('%', :municipio, '%'))
                )
            AND (
                    :uf = ''
                    OR UPPER(p.uf) = UPPER(:uf)
                )
            AND (
                    :categoria = ''
            OR EXISTS (
                    SELECT pc.id
                    FROM ProfissionalCategoria pc
                    JOIN pc.categoria c
                    WHERE pc.profissional = p
                    AND c.ativa = true
                    AND LOWER(c.nome) = LOWER(:categoria)
                )
        )

            """
    )
    Page<PerfilProfissional> buscarProfissionaisPublicos(
            @Param("situacao") SituacaoProfissional situacao,
            @Param("tipo") TipoUsuario tipo,
            @Param("municipio") String municipio,
            @Param("uf") String uf,
            @Param("categoria") String categoria,
            Pageable pageable
    );
}
