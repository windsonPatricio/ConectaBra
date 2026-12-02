package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.SolicitacaoServico;
import br.com.conectaobra.domain.enums.StatusSolicitacao;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface SolicitacaoServicoRepository
        extends JpaRepository<SolicitacaoServico, UUID> {

    Page<SolicitacaoServico> findByCliente_Id(
            UUID clienteId,
            Pageable pageable
    );

    Page<SolicitacaoServico> findByProfissional_Id(
            UUID profissionalId,
            Pageable pageable
    );

    Optional<SolicitacaoServico> findByIdAndCliente_Id(
            UUID id,
            UUID clienteId
    );

    Optional<SolicitacaoServico> findByIdAndProfissional_Id(
            UUID id,
            UUID profissionalId
    );

    Page<SolicitacaoServico> findByStatus(
            StatusSolicitacao status,
            Pageable pageable
    );
}