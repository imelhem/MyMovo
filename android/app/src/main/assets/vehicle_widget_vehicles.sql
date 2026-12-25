SELECT id, COALESCE(NULLIF(TRIM(name), ''), TRIM(make || ' ' || model)) AS label,
       license_plate, photo_uri, odometer, odometer_unit
FROM vehicles WHERE is_active = 1 ORDER BY label COLLATE NOCASE, id
