package com.buysell.api.listing;

import com.buysell.api.common.ApiException;
import com.fasterxml.jackson.annotation.JsonProperty;
import java.time.Duration;
import java.util.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

/**
 * Address search through Nominatim. Its usage policy allows at most one request per second for the
 * whole app, requires an identifying User-Agent, forbids search-as-you-type and expects caching.
 * Set NOMINATIM_URL to an empty value to switch search off.
 */
@RestController
public class PlaceController {
    public record Place(String name, double latitude, double longitude) {}

    record Result(@JsonProperty("display_name") String name, String lat, String lon) {}

    private final RestClient client;
    private final boolean enabled;
    private final Map<String, List<Place>> cache = new LinkedHashMap<>(16, 0.75f, true) {
        @Override
        protected boolean removeEldestEntry(Map.Entry<String, List<Place>> eldest) {
            return size() > 500;
        }
    };
    private long lastCall;

    public PlaceController(RestClient.Builder builder, @Value("${app.places-url}") String url) {
        var factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(5));
        factory.setReadTimeout(Duration.ofSeconds(5));
        enabled = !url.isBlank();
        client = builder.requestFactory(factory)
                .baseUrl(url)
                .defaultHeader("User-Agent", "BuySell/1.0 (com.buysell.buysell)")
                .build();
    }

    @GetMapping("/api/places")
    public synchronized List<Place> search(@RequestParam String q) {
        String query = q.trim().toLowerCase();
        if (!enabled) throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Location search is switched off");
        if (query.length() < 3 || query.length() > 120) throw ApiException.badRequest("Type 3 to 120 characters");
        List<Place> known = cache.get(query);
        if (known != null) return known;
        if (System.currentTimeMillis() - lastCall < 1100) {
            throw new ApiException(HttpStatus.TOO_MANY_REQUESTS, "Search is busy. Try again in a moment");
        }
        lastCall = System.currentTimeMillis();
        try {
            List<Result> results = client.get()
                    .uri(u -> u.path("/search")
                            .queryParam("q", "{q}")
                            .queryParam("format", "jsonv2")
                            .queryParam("limit", 5)
                            .build(query))
                    .retrieve()
                    .body(new ParameterizedTypeReference<List<Result>>() {});
            List<Place> places = results == null ? List.of() : results.stream()
                    .map(r -> new Place(r.name(), Double.parseDouble(r.lat()), Double.parseDouble(r.lon())))
                    .toList();
            cache.put(query, places);
            return places;
        } catch (RestClientException e) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Location search is unavailable right now");
        }
    }
}
