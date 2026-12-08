<?php
header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

require __DIR__ . '/../config/database.php';


$table_name = "employees";

$action = $_POST['action'] ?? '';

$response = [
    'status'  => 'error',
    'message' => 'Invalid request.'
];

/**
 * Removes spaces from the start and end of a value.
 * Returns null if nothing is left (empty or only spaces).
 */
function nullIfEmpty($value)
{
    $value = trim((string)$value);

    if ($value === '') {
        return null;
    }
    return $value;
}

/**
 * Checks the form fields for create/update.
 * Returns two things: the cleaned employee data, and a list of errors
 * (an empty list means everything is valid).
 */
function validate_employee(array $input): array
{
    $errors = [];

    // 1. Clean every field (trim spaces, empty becomes null)
    $name         = nullIfEmpty($input['name'] ?? '');
    $email        = nullIfEmpty($input['email'] ?? '');
    $designation  = nullIfEmpty($input['designation'] ?? '');
    $department   = nullIfEmpty($input['department'] ?? '');
    $joining_date = nullIfEmpty($input['joining_date'] ?? '');

    // 2. Name: required, max 100 characters
    if ($name === null) {
        $errors['name'] = 'name is required.';
    } elseif (mb_strlen($name) > 100) {
        $errors['name'] = 'name must be at most 100 characters.';
    }

    // 3. Email: required, max 150 characters, must look like an email
    if ($email === null) {
        $errors['email'] = 'email is required.';
    } elseif (mb_strlen($email) > 150) {
        $errors['email'] = 'email must be at most 150 characters.';
    } elseif (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        $errors['email'] = 'Invalid email address.';
    }

    // 4. Designation: required, max 100 characters
    if ($designation === null) {
        $errors['designation'] = 'designation is required.';
    } elseif (mb_strlen($designation) > 100) {
        $errors['designation'] = 'designation must be at most 100 characters.';
    }

    // 5. Department: required, max 100 characters
    if ($department === null) {
        $errors['department'] = 'department is required.';
    } elseif (mb_strlen($department) > 100) {
        $errors['department'] = 'department must be at most 100 characters.';
    }

    // 6. Joining date: required, must be a real date in YYYY-MM-DD format.
    //    Reading it back and comparing catches dates like 2020-02-30.
    $date = false;
    if ($joining_date !== null) {
        $date = DateTime::createFromFormat('Y-m-d', $joining_date);
    }
    if ($date === false || $date->format('Y-m-d') !== $joining_date) {
        $errors['joining_date'] = 'joining_date is required in YYYY-MM-DD format.';
    }

    // 7. Active: 1 (active) if not sent. "1", "true", "yes", "on" mean active.
    $is_active = 1;
    if (isset($input['is_active']) && $input['is_active'] !== '') {
        if (filter_var($input['is_active'], FILTER_VALIDATE_BOOLEAN)) {
            $is_active = 1;
        } else {
            $is_active = 0;
        }
    }

    $employee = [
        'name'         => $name,
        'email'        => $email,
        'designation'  => $designation,
        'department'   => $department,
        'joining_date' => $joining_date,
        'is_active'    => $is_active,
    ];

    return [$employee, $errors];
}

function email_exists(PDO $con, string $table, string $email, int $exclude_id = 0): bool
{
    $stmt = $con->prepare("SELECT COUNT(*) FROM $table WHERE email = :email AND id <> :id");
    $stmt->execute([':email' => $email, ':id' => $exclude_id]);
    $count = $stmt->fetchColumn();

    return $count > 0;
}

 # adds is_highlighted: active AND MORE than 5 years of service

function fix_row(array $row): array
{
    $row['id']        = (int)$row['id'];
    $row['is_active'] = (bool)$row['is_active'];

    $joining_date = new DateTime($row['joining_date']);
    $today        = new DateTime('today');

    // Years of service (0 if the joining date is in the future)
    if ($joining_date > $today) {
        $row['years_of_service'] = 0;
    } else {
        $row['years_of_service'] = $joining_date->diff($today)->y;
    }

    // The date exactly 5 years ago
    $five_years_ago = new DateTime('today');
    $five_years_ago->modify('-5 years');

    // Joined BEFORE that date = more than 5 years (exactly 5 years is not enough)
    $row['is_highlighted'] = $row['is_active'] && $joining_date < $five_years_ago;

    return $row;
}

try {
    switch ($action) {

        case "create":
        case "update":
            $id = (int)($_POST['id'] ?? 0);
            $is_update = ($action === "update");

            if ($is_update && $id <= 0) {
                echo json_encode(['status' => 'error', 'message' => 'id is required.']);
                exit;
            }

            list($employee, $errors) = validate_employee($_POST);
            if ($errors) {
                echo json_encode(['status' => 'error', 'msg' => 'validation', 'message' => reset($errors), 'errors' => $errors]);
                exit;
            }

            if (email_exists($con, $table_name, $employee['email'], $is_update ? $id : 0)) {
                echo json_encode(['status' => 'error', 'msg' => 'duplicate', 'message' => 'Email already exists.']);
                exit;
            }

            if (!$is_update) {
                $stmt = $con->prepare("INSERT INTO $table_name (name, email, designation, department, joining_date, is_active)
                                       VALUES (:name, :email, :designation, :department, :joining_date, :is_active)");
                $stmt->execute([
                    ':name' => $employee['name'], ':email' => $employee['email'], ':designation' => $employee['designation'],
                    ':department' => $employee['department'], ':joining_date' => $employee['joining_date'], ':is_active' => $employee['is_active']
                ]);
                $response = [
                    'status'  => 'success',
                    'msg'     => 'create_update',
                    'message' => 'Inserted successfully.',
                    'id'      => (int)$con->lastInsertId()
                ];
            } else {
                $stmt = $con->prepare("UPDATE $table_name
                                       SET name = :name, email = :email, designation = :designation,
                                           department = :department, joining_date = :joining_date, is_active = :is_active
                                       WHERE id = :id");
                $stmt->execute([
                    ':name' => $employee['name'], ':email' => $employee['email'], ':designation' => $employee['designation'],
                    ':department' => $employee['department'], ':joining_date' => $employee['joining_date'],
                    ':is_active' => $employee['is_active'], ':id' => $id
                ]);
                // rowCount can be 0 if nothing changed, so check existence
                $check_stmt = $con->prepare("SELECT COUNT(*) FROM $table_name WHERE id = :id");
                $check_stmt->execute([':id' => $id]);
                if ($check_stmt->fetchColumn() == 0) {
                    $response = ['status' => 'error', 'message' => 'Employee not found.'];
                } else {
                    $response = ['status' => 'success', 'msg' => 'update', 'message' => 'Updated successfully.'];
                }
            }
            echo json_encode($response);
            break;

        case "list":
            $where = [];
            $params = [];

            $search = trim($_POST['search'] ?? '');
            if ($search !== '') {
                $where[] = "(name LIKE :s1 OR email LIKE :s2 OR designation LIKE :s3 OR department LIKE :s4)";
                foreach (['s1', 's2', 's3', 's4'] as $key) {
                    $params[":$key"] = "%$search%";
                }
            }
            if (isset($_POST['is_active']) && $_POST['is_active'] !== '') {
                $where[] = "is_active = :is_active";
                $params[':is_active'] = (int)$_POST['is_active'];
            }
            $where_sql = $where ? 'WHERE ' . implode(' AND ', $where) : '';

            $page   = max(1, (int)($_POST['page'] ?? 1));
            $limit  = min(100, max(1, (int)($_POST['limit'] ?? 20)));
            $offset = ($page - 1) * $limit;

            $stmt = $con->prepare("SELECT COUNT(*) FROM $table_name $where_sql");
            $stmt->execute($params);
            $total = (int)$stmt->fetchColumn();

            $stmt = $con->prepare("SELECT * FROM $table_name $where_sql ORDER BY id DESC LIMIT $limit OFFSET $offset");
            $stmt->execute($params);
            $rows = array_map('fix_row', $stmt->fetchAll());

            echo json_encode([
                'status' => 'success',
                'data'   => $rows,
                'meta'   => ['page' => $page, 'limit' => $limit, 'total' => $total, 'total_pages' => (int)ceil($total / $limit)]
            ]);
            break;

        case "get":
            $id = (int)($_POST['id'] ?? 0);
            $stmt = $con->prepare("SELECT * FROM $table_name WHERE id = :id");
            $stmt->execute([':id' => $id]);
            $row = $stmt->fetch();
            if (!$row) {
                echo json_encode(['status' => 'error', 'message' => 'Employee not found.']);
                break;
            }
            echo json_encode(['status' => 'success', 'data' => fix_row($row)]);
            break;

        case "delete":
            $id = (int)($_POST['id'] ?? 0);
            $stmt = $con->prepare("DELETE FROM $table_name WHERE id = :id");
            $stmt->execute([':id' => $id]);
            $response = $stmt->rowCount() > 0
                ? ['status' => 'success', 'msg' => 'delete', 'message' => 'Deleted successfully.']
                : ['status' => 'error', 'message' => 'Employee not found.'];
            echo json_encode($response);
            break;

        default:
            echo json_encode($response);
            break;
    }
} catch (Throwable $exception) {
    error_log('employees.php: ' . $exception->getMessage());
    echo json_encode(['status' => 'error', 'message' => 'Unable to process the request.']);
}
