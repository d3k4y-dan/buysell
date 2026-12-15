package com.buysell.api.listing;

import com.buysell.api.common.ApiException;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.*;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.web.multipart.MultipartFile;

@Component
public class ImageStorage {
    private final Path root;

    public ImageStorage(@Value("${app.upload-dir}") String dir) throws IOException {
        root = Files.createDirectories(Path.of(dir).toAbsolutePath().normalize());
    }

    /** The type comes from the file's first bytes; the client's name and content type are ignored. */
    public String save(MultipartFile file) {
        try {
            byte[] data = file.getBytes();
            String name = UUID.randomUUID() + "." + extension(data);
            Files.write(root.resolve(name), data);
            return name;
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
    }

    public Path path(String name) {
        if (!name.matches("[0-9a-f-]{36}\\.(jpg|png|webp)")) throw ApiException.notFound("Image");
        return root.resolve(name);
    }

    public void delete(String name) {
        try {
            Files.deleteIfExists(path(name));
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
    }

    private static String extension(byte[] d) {
        if (d.length > 12) {
            if ((d[0] & 0xFF) == 0xFF && (d[1] & 0xFF) == 0xD8) return "jpg";
            if ((d[0] & 0xFF) == 0x89 && d[1] == 'P' && d[2] == 'N' && d[3] == 'G') return "png";
            if (d[0] == 'R' && d[1] == 'I' && d[2] == 'F' && d[3] == 'F' && d[8] == 'W' && d[9] == 'E') return "webp";
        }
        throw ApiException.badRequest("Only JPG, PNG or WebP images are allowed");
    }
}
