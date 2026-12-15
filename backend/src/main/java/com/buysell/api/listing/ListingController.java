package com.buysell.api.listing;

import com.buysell.api.listing.ListingService.Filter;
import com.buysell.api.user.CurrentUser;
import jakarta.validation.Valid;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.http.*;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api")
public class ListingController {
    private final ListingService service;
    private final CategoryRepository categories;
    private final ImageStorage storage;
    private final CurrentUser current;

    public ListingController(ListingService service, CategoryRepository categories, ImageStorage storage,
                             CurrentUser current) {
        this.service = service;
        this.categories = categories;
        this.storage = storage;
        this.current = current;
    }

    @GetMapping("/categories")
    public List<Map<String, Object>> categories() {
        return categories.findAll().stream()
                .map(c -> Map.<String, Object>of("id", c.getId(), "name", c.getName())).toList();
    }

    @GetMapping("/listings")
    public PageDto<ListingDto> search(
            @RequestParam(required = false) String q,
            @RequestParam(required = false) Short categoryId,
            @RequestParam(required = false) Condition condition,
            @RequestParam(required = false) String city,
            @RequestParam(required = false) BigDecimal minPrice,
            @RequestParam(required = false) BigDecimal maxPrice,
            @RequestParam(defaultValue = "newest") String sort,
            @RequestParam(defaultValue = "0") int page) {
        return service.search(
                new Filter(q, categoryId, condition, city, minPrice, maxPrice, null, Status.ACTIVE), sort, page);
    }

    @GetMapping("/me/listings")
    public PageDto<ListingDto> mine(@RequestParam(defaultValue = "0") int page) {
        return service.search(
                new Filter(null, null, null, null, null, null, current.id(), null), "newest", page);
    }

    @GetMapping("/me/favorites")
    public PageDto<ListingDto> favorites(@RequestParam(defaultValue = "0") int page) {
        return service.favorites(page);
    }

    @GetMapping("/listings/{id}")
    public ListingDto view(@PathVariable Long id) { return service.view(id); }

    @PostMapping("/listings")
    @ResponseStatus(HttpStatus.CREATED)
    public ListingDto create(@Valid @RequestBody ListingRequest r) { return service.create(r); }

    @PutMapping("/listings/{id}")
    public ListingDto update(@PathVariable Long id, @Valid @RequestBody ListingRequest r) {
        return service.update(id, r);
    }

    @DeleteMapping("/listings/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable Long id) { service.delete(id); }

    @PutMapping("/listings/{id}/sold")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void sold(@PathVariable Long id, @RequestParam boolean value) { service.setSold(id, value); }

    @PutMapping("/listings/{id}/favorite")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void favorite(@PathVariable Long id, @RequestParam boolean value) { service.setFavorite(id, value); }

    @PostMapping(value = "/listings/{id}/images", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ListingDto addImage(@PathVariable Long id, @RequestParam MultipartFile file) {
        return service.addImage(id, file);
    }

    @DeleteMapping("/listings/{id}/images/{imageId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteImage(@PathVariable Long id, @PathVariable Long imageId) {
        service.deleteImage(id, imageId);
    }

    @GetMapping("/images/{name}")
    public ResponseEntity<Resource> image(@PathVariable String name) {
        var file = new FileSystemResource(storage.path(name));
        if (!file.exists()) return ResponseEntity.notFound().build();
        MediaType type = MediaTypeFactory.getMediaType(file).orElse(MediaType.APPLICATION_OCTET_STREAM);
        return ResponseEntity.ok().contentType(type)
                .header(HttpHeaders.CACHE_CONTROL, "public, max-age=31536000, immutable")
                .body(file);
    }
}
