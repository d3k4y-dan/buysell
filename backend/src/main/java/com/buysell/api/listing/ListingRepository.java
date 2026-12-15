package com.buysell.api.listing;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.*;
import org.springframework.data.repository.query.Param;

public interface ListingRepository extends JpaRepository<Listing, Long>, JpaSpecificationExecutor<Listing> {
    @Modifying
    @Query("update Listing l set l.views = l.views + 1 where l.id = :id")
    void addView(@Param("id") Long id);

    @Query(value = """
            select l.* from listings l join favorites f on f.listing_id = l.id
            where f.user_id = :userId and l.status <> 'REMOVED' order by f.created_at desc""",
            countQuery = """
            select count(*) from listings l join favorites f on f.listing_id = l.id
            where f.user_id = :userId and l.status <> 'REMOVED'""",
            nativeQuery = true)
    Page<Listing> findFavorites(@Param("userId") Long userId, Pageable page);

    long countByStatus(Status status);
}
