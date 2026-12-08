<?php

header('Content-Type: application/json');

echo json_encode([
    'status' => 'success',
    'message' => 'Employee Management API is running'
]);