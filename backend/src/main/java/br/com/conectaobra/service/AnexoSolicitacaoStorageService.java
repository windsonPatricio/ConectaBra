package br.com.conectaobra.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardOpenOption;
import java.util.UUID;

@Service
public class AnexoSolicitacaoStorageService {

    private static final long TAMANHO_MAXIMO =
            5L * 1024 * 1024;

    private final Path diretorio;

    public AnexoSolicitacaoStorageService(
            @Value("${app.upload.solicitacoes.diretorio}")
            String diretorio) {

        this.diretorio = Paths.get(diretorio)
                .toAbsolutePath()
                .normalize();
    }

    public ArquivoArmazenado salvar(MultipartFile arquivo) {

        if (arquivo == null || arquivo.isEmpty()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Selecione uma imagem."
            );
        }

        if (arquivo.getSize() > TAMANHO_MAXIMO) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "A imagem deve ter no máximo 5 MB."
            );
        }

        try {
            byte[] conteudo = arquivo.getBytes();

            String extensao = identificarFormato(conteudo);

            String nomeArquivo =
                    UUID.randomUUID() + "." + extensao;

            Files.createDirectories(diretorio);

            Path destino = diretorio.resolve(nomeArquivo)
                    .normalize();

            if (!destino.startsWith(diretorio)) {
                throw new ResponseStatusException(
                        HttpStatus.BAD_REQUEST,
                        "Caminho de arquivo inválido."
                );
            }

            Files.write(
                    destino,
                    conteudo,
                    StandardOpenOption.CREATE_NEW,
                    StandardOpenOption.WRITE
            );

            return new ArquivoArmazenado(
                    nomeArquivo,
                    obterMime(extensao)
            );

        } catch (IOException e) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR,
                    "Não foi possível armazenar o anexo."
            );
        }
    }

    public Path localizar(String nomeArquivo) {

        validarNomeArquivo(nomeArquivo);

        Path arquivo = diretorio.resolve(nomeArquivo)
                .normalize();

        if (!arquivo.startsWith(diretorio)) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Caminho de arquivo inválido."
            );
        }

        if (!Files.isRegularFile(arquivo)) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Arquivo não encontrado."
            );
        }

        return arquivo;
    }

    public void excluir(String nomeArquivo) {

        if (nomeArquivo == null || nomeArquivo.isBlank()) {
            return;
        }

        validarNomeArquivo(nomeArquivo);

        Path arquivo = diretorio.resolve(nomeArquivo)
                .normalize();

        if (!arquivo.startsWith(diretorio)) {
            return;
        }

        try {
            Files.deleteIfExists(arquivo);
        } catch (IOException e) {
            throw new IllegalStateException(
                    "Não foi possível excluir o anexo.",
                    e
            );
        }
    }

    private void validarNomeArquivo(String nomeArquivo) {

        if (nomeArquivo == null
                || !nomeArquivo.matches(
                "[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-"
                + "[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-"
                + "[a-fA-F0-9]{12}\\.(jpg|png|webp)")) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Nome de arquivo inválido."
            );
        }
    }

    private String obterMime(String extensao) {

        return switch (extensao) {
            case "jpg" -> "image/jpeg";
            case "png" -> "image/png";
            case "webp" -> "image/webp";
            default -> throw new IllegalArgumentException(
                    "Formato não suportado."
            );
        };
    }

    private String identificarFormato(byte[] bytes) {

        // JPEG
        if (bytes.length >= 3
                && (bytes[0] & 0xFF) == 0xFF
                && (bytes[1] & 0xFF) == 0xD8
                && (bytes[2] & 0xFF) == 0xFF) {
            return "jpg";
        }

        // PNG
        if (bytes.length >= 8
                && (bytes[0] & 0xFF) == 0x89
                && bytes[1] == 0x50
                && bytes[2] == 0x4E
                && bytes[3] == 0x47
                && bytes[4] == 0x0D
                && bytes[5] == 0x0A
                && bytes[6] == 0x1A
                && bytes[7] == 0x0A) {
            return "png";
        }

        // WEBP
        if (bytes.length >= 12
                && bytes[0] == 'R'
                && bytes[1] == 'I'
                && bytes[2] == 'F'
                && bytes[3] == 'F'
                && bytes[8] == 'W'
                && bytes[9] == 'E'
                && bytes[10] == 'B'
                && bytes[11] == 'P') {
            return "webp";
        }

        throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Formato inválido. Envie JPEG, PNG ou WEBP."
        );
    }

    public byte[] ler(String nomeArquivo) {

    Path arquivo = localizar(nomeArquivo);

    try {
        return Files.readAllBytes(arquivo);

    } catch (IOException e) {
        throw new ResponseStatusException(
                HttpStatus.INTERNAL_SERVER_ERROR,
                "Não foi possível ler o anexo."
        );
    }
    }

    public record ArquivoArmazenado(
            String nomeArquivo,
            String tipoMime
    ) {
    }
}