
package br.com.conectaobra.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;

import java.net.URI;

@Service
public class SupabaseStorageService {

    private final RestClient restClient;
    private final String supabaseUrl;

    public SupabaseStorageService(
            RestClient.Builder builder,
            @Value("${supabase.url}") String supabaseUrl,
            @Value("${supabase.secret-key}") String secretKey) {

        this.supabaseUrl = supabaseUrl.replaceAll("/+$", "");

        this.restClient = builder
        .baseUrl(this.supabaseUrl)
        .defaultHeader("apikey", secretKey)
        .defaultHeader("Authorization", "Bearer " + secretKey)
        .build();
    }

    public void salvar(
            String bucket,
            String nomeArquivo,
            byte[] conteudo,
            String tipoMime) {

        try {
            restClient.post()
                    .uri(uri(bucket, nomeArquivo))
                    .contentType(MediaType.parseMediaType(tipoMime))
                    .header("x-upsert", "false")
                    .body(conteudo)
                    .retrieve()
                    .toBodilessEntity();

        } catch (Exception e) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_GATEWAY,
                    "Não foi possível enviar o arquivo ao Supabase.",
                    e
            );
        }
    }

    public byte[] ler(
            String bucket,
            String nomeArquivo) {

        try {
            return restClient.get()
                    .uri(uri(bucket, nomeArquivo))
                    .retrieve()
                    .body(byte[].class);

        } catch (Exception e) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_GATEWAY,
                    "Não foi possível recuperar o arquivo do Supabase.",
                    e
            );
        }
    }

    public void excluir(
            String bucket,
            String nomeArquivo) {

        try {
            restClient.delete()
                    .uri(uri(bucket, nomeArquivo))
                    .retrieve()
                    .toBodilessEntity();

        } catch (Exception e) {
            throw new IllegalStateException(
                    "Não foi possível excluir o arquivo do Supabase.",
                    e
            );
        }
    }

    public String urlPublica(
            String bucket,
            String nomeArquivo) {

        return supabaseUrl
                + "/storage/v1/object/public/"
                + bucket
                + "/"
                + nomeArquivo;
    }

    private URI uri(String bucket, String nomeArquivo) {

        return URI.create(
                supabaseUrl
                        + "/storage/v1/object/"
                        + bucket
                        + "/"
                        + nomeArquivo
        );
    }
}
