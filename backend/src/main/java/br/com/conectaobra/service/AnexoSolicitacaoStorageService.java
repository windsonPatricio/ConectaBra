
package br.com.conectaobra.service;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.util.UUID;

@Service
public class AnexoSolicitacaoStorageService {

    private static final String BUCKET = "anexos-solicitacoes";
    private static final long TAMANHO_MAXIMO = 5L * 1024 * 1024;

    private final SupabaseStorageService storage;

    public AnexoSolicitacaoStorageService(
            SupabaseStorageService storage) {
        this.storage = storage;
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

            String nomeArquivo = UUID.randomUUID()
                    + "." + extensao;

            String mime = obterMime(extensao);

            storage.salvar(
                    BUCKET,
                    nomeArquivo,
                    conteudo,
                    mime
            );

            return new ArquivoArmazenado(
                    nomeArquivo,
                    mime
            );

        } catch (IOException e) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR,
                    "Não foi possível processar o anexo.",
                    e
            );
        }
    }

    public byte[] ler(String nomeArquivo) {

        validarNomeArquivo(nomeArquivo);

        return storage.ler(BUCKET, nomeArquivo);
    }

    public void excluir(String nomeArquivo) {

        if (nomeArquivo == null || nomeArquivo.isBlank()) {
            return;
        }

        validarNomeArquivo(nomeArquivo);

        storage.excluir(BUCKET, nomeArquivo);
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

        if (bytes.length >= 3
                && (bytes[0] & 0xFF) == 0xFF
                && (bytes[1] & 0xFF) == 0xD8
                && (bytes[2] & 0xFF) == 0xFF) {
            return "jpg";
        }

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

    public record ArquivoArmazenado(
            String nomeArquivo,
            String tipoMime
    ) {
    }
}
