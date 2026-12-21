-- Going back, the numbers and the title of the movement are read as text that
-- cannot be NULL, so a NULL one is made empty again. The lists were read
-- either way, and the copyright was NULL already before this.
UPDATE scores SET
    work_number     = COALESCE(work_number, ''),
    movement_number = COALESCE(movement_number, ''),
    movement_title  = COALESCE(movement_title, '');
