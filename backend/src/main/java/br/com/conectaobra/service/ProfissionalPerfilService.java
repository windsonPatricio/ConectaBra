package br.com.conectaobra.service;

import br.com.conectaobra.domain.entity.*;
import br.com.conectaobra.domain.enums.TipoUsuario;
import br.com.conectaobra.dto.*;
import br.com.conectaobra.repository.*;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.net.URI;
import java.util.*;
import java.util.regex.Pattern;

import org.springframework.web.multipart.MultipartFile;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

@Service
@Transactional(readOnly = true)
public class ProfissionalPerfilService {

    private final UsuarioRepository usuarioRepository;
    private final FotoPerfilStorageService fotoStorage;
    private final PerfilProfissionalRepository perfilRepository;
    private final CategoriaServicoRepository categoriaRepository;
    private final ProfissionalCategoriaRepository associacaoRepository;
    

    private static final Pattern TELEFONE_E164 =
            Pattern.compile("^\\+[1-9]\\d{7,14}$");

    public ProfissionalPerfilService(
            UsuarioRepository usuarioRepository,
            PerfilProfissionalRepository perfilRepository,
            CategoriaServicoRepository categoriaRepository,
            ProfissionalCategoriaRepository associacaoRepository,
            FotoPerfilStorageService fotoStorage) {

        this.usuarioRepository = usuarioRepository;
        this.perfilRepository = perfilRepository;
        this.categoriaRepository = categoriaRepository;
        this.associacaoRepository = associacaoRepository;
        this.fotoStorage = fotoStorage;
    }

    public PerfilProfissionalResponse obter(UUID usuarioId) {

        PerfilProfissional perfil = buscarPerfil(usuarioId);

        return converter(perfil);
    }

    @Transactional
    public PerfilProfissionalResponse atualizar(
            UUID usuarioId,
            AtualizarPerfilProfissionalRequest request) {

        PerfilProfissional perfil = buscarPerfil(usuarioId);

        if (request.descricao() != null) {
            String descricao = limpar(request.descricao());

            if (descricao != null && descricao.length() > 5000) {
                throw new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "A descrição deve ter no máximo 5000 caracteres."
                );
            }

            perfil.setDescricao(descricao);
        }

        if (request.whatsappE164() != null) {
            String whatsapp = limpar(request.whatsappE164());

            if (whatsapp != null &&
                    !TELEFONE_E164.matcher(whatsapp).matches()) {

                throw new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "Informe um WhatsApp válido no formato internacional."
                );
            }

            perfil.setWhatsappE164(whatsapp);
        }

        if (request.municipio() != null) {
            String municipio = limpar(request.municipio());

            if (municipio != null && municipio.length() > 120) {
                throw new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "O município deve ter no máximo 120 caracteres."
                );
            }

            perfil.setMunicipio(municipio);
        }

        if (request.uf() != null) {
            String uf = limpar(request.uf());

            if (uf != null && !uf.matches("[a-zA-Z]{2}")) {
                throw new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "Informe uma UF válida com duas letras."
                );
            }

            perfil.setUf(
                    uf == null ? null : uf.toUpperCase(Locale.ROOT)
            );
        }

        if (request.fotoUrl() != null) {
            String fotoUrl = limpar(request.fotoUrl());

            validarFotoUrl(fotoUrl);

            perfil.setFotoUrl(fotoUrl);
        }

        if (request.categoriasIds() != null) {
            atualizarCategorias(perfil, request.categoriasIds());
        }

        perfilRepository.save(perfil);

        return converter(perfil);
    }

    private PerfilProfissional buscarPerfil(UUID usuarioId) {

        Usuario usuario = usuarioRepository.findById(usuarioId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Usuário não encontrado."
                ));

        if (!Boolean.TRUE.equals(usuario.getAtivo())) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Sua conta está inativa."
            );
        }

        if (usuario.getTipo() != TipoUsuario.PROFISSIONAL) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Esta funcionalidade é exclusiva para profissionais."
            );
        }

        return perfilRepository.findByUsuario_Id(usuarioId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Perfil profissional não encontrado."
                ));
    }

    private void atualizarCategorias(
            PerfilProfissional perfil,
            List<UUID> categoriasIds) {

        if (categoriasIds.stream().anyMatch(Objects::isNull)) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "A lista de categorias contém um ID inválido."
            );
        }

        Set<UUID> idsSolicitados = new LinkedHashSet<>(categoriasIds);

        if (idsSolicitados.size() != categoriasIds.size()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Não informe categorias repetidas."
            );
        }

        List<CategoriaServico> categorias =
                categoriaRepository.findAllById(idsSolicitados);

        if (categorias.size() != idsSolicitados.size()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Uma ou mais categorias não foram encontradas."
            );
        }

        for (CategoriaServico categoria : categorias) {
            if (!Boolean.TRUE.equals(categoria.getAtiva())) {
                throw new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "Não é possível selecionar uma categoria inativa."
                );
            }
        }

        List<ProfissionalCategoria> atuais =
                associacaoRepository.findByProfissional_Id(perfil.getId());

        Map<UUID, ProfissionalCategoria> atuaisPorCategoria =
                new HashMap<>();

        for (ProfissionalCategoria associacao : atuais) {
            atuaisPorCategoria.put(
                    associacao.getCategoria().getId(),
                    associacao
            );
        }

        List<ProfissionalCategoria> remover = atuais.stream()
                .filter(a -> !idsSolicitados.contains(
                        a.getCategoria().getId()
                ))
                .toList();

        associacaoRepository.deleteAll(remover);

        List<ProfissionalCategoria> adicionar = categorias.stream()
                .filter(c -> !atuaisPorCategoria.containsKey(c.getId()))
                .map(c -> new ProfissionalCategoria(perfil, c))
                .toList();

        associacaoRepository.saveAll(adicionar);
    }

    @Transactional
public PerfilProfissionalResponse atualizarFoto(
        UUID usuarioId,
        MultipartFile arquivo) {

    PerfilProfissional perfil = buscarPerfil(usuarioId);

    String fotoAnterior = perfil.getFotoUrl();

    String novaFoto = fotoStorage.salvar(arquivo);

    try {
        perfil.setFotoUrl(novaFoto);

        perfilRepository.save(perfil);

        TransactionSynchronizationManager.registerSynchronization(
                new TransactionSynchronization() {

                    @Override
                    public void afterCommit() {
                        fotoStorage.excluirPorUrl(fotoAnterior);
                    }

                    @Override
                    public void afterCompletion(int status) {
                        if (status != TransactionSynchronization.STATUS_COMMITTED) {
                            fotoStorage.excluirPorUrl(novaFoto);
                        }
                    }
                }
        );

        return converter(perfil);

    } catch (RuntimeException e) {
        fotoStorage.excluirPorUrl(novaFoto);
        throw e;
    }
}

    private void validarFotoUrl(String fotoUrl) {

        if (fotoUrl == null) {
            return;
        }

        try {
            URI uri = URI.create(fotoUrl);

            boolean protocoloValido =
                    "http".equalsIgnoreCase(uri.getScheme())
                    || "https".equalsIgnoreCase(uri.getScheme());

            if (!protocoloValido || uri.getHost() == null) {
                throw new IllegalArgumentException();
            }

        } catch (IllegalArgumentException e) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Informe uma URL de foto válida."
            );
        }
    }

    private String limpar(String valor) {

        if (valor == null || valor.isBlank()) {
            return null;
        }

        return valor.trim();
    }

    private PerfilProfissionalResponse converter(
            PerfilProfissional perfil) {

        List<CategoriaProfissionalResponse> categorias =
                associacaoRepository.findByProfissional_Id(perfil.getId())
                        .stream()
                        .map(associacao ->
                                new CategoriaProfissionalResponse(
                                        associacao.getCategoria().getId(),
                                        associacao.getCategoria().getNome()
                                )
                        )
                        .sorted(Comparator.comparing(
                                CategoriaProfissionalResponse::nome,
                                String.CASE_INSENSITIVE_ORDER
                        ))
                        .toList();

        return new PerfilProfissionalResponse(
                perfil.getId(),
                perfil.getUsuario().getNome(),
                perfil.getDescricao(),
                perfil.getWhatsappE164(),
                perfil.getMunicipio(),
                perfil.getUf(),
                perfil.getFotoUrl(),
                perfil.getSituacao(),
                categorias
        );
    }
}