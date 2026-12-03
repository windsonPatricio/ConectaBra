package br.com.conectaobra.repository;

import br.com.conectaobra.domain.entity.RecuperacaoSenha;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;

import java.util.Optional;
import java.util.UUID;

public interface RecuperacaoSenhaRepository
        extends JpaRepository<RecuperacaoSenha, UUID> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<RecuperacaoSenha>
    findFirstByUsuario_IdAndUtilizadoEmIsNullOrderByCriadoEmDesc(
            UUID usuarioId
    );

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<RecuperacaoSenha>
    findFirstByUsuario_IdOrderByCriadoEmDesc(UUID usuarioId);
}