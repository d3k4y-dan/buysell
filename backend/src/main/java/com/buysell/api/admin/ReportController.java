package com.buysell.api.admin;

import com.buysell.api.listing.ListingService;
import com.buysell.api.user.CurrentUser;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;

@RestController
public class ReportController {
    public record ReportRequest(@NotBlank @Size(max = 500) String reason) {}

    private final ListingService listings;
    private final CurrentUser current;
    private final JdbcTemplate jdbc;

    public ReportController(ListingService listings, CurrentUser current, JdbcTemplate jdbc) {
        this.listings = listings;
        this.current = current;
        this.jdbc = jdbc;
    }

    @PostMapping("/api/listings/{id}/report")
    @ResponseStatus(HttpStatus.CREATED)
    public void report(@PathVariable Long id, @Valid @RequestBody ReportRequest r) {
        listings.find(id);
        jdbc.update("""
                insert into reports (listing_id, reporter_id, reason) values (?, ?, ?)
                on conflict (listing_id, reporter_id) do update set reason = excluded.reason, resolved = false""",
                id, current.id(), r.reason().trim());
    }
}
